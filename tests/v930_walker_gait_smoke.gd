extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var a: Node3D
	var ground_actor: Node3D
	for tick in 1500:
		if not is_instance_valid(g):
			print("GAIT FAIL level exited")
			quit(1)
			return
		for z in g.wave_actors:
			if z.has_meta(&"d1_ground_elapsed"): ground_actor=z
			if z==ground_actor and not z.has_meta(&"d1_ground_elapsed") and z.has_meta(&"d1_gait_phase") and z.is_inside_tree() and float(z.get_meta("attack",-1.0)) < 0:
				a=z
				break
		if a: break
		await process_frame
	if not a:
		print("GAIT FAIL no live ordinary walker")
		quit(1)
		return
	var rig: Skeleton3D = a.get_node("CharacterSkeleton")
	var li:=rig.find_bone("Leg_L")
	var ri:=rig.find_bone("Leg_R")
	var start:=a.position
	var l0:=rig.get_bone_pose_rotation(li)
	var r0:=rig.get_bone_pose_rotation(ri)
	var dl:=0.0
	var dr:=0.0
	for tick in 35:
		await process_frame
		dl=maxf(dl,l0.angle_to(rig.get_bone_pose_rotation(li)))
		dr=maxf(dr,r0.angle_to(rig.get_bone_pose_rotation(ri)))
	var travel:=a.position.distance_to(start)
	# Stage a blocked advance on this live actor; retain the normal update loop.
	a.set_meta("speed",0.0)
	a.position = g.player.position + Vector3(4,0,0)
	for other in g.wave_actors:
		if other != a: other.position += Vector3(25,0,25)
	for tick in 75: await process_frame
	var stopped:=a.position
	var phase:=float(a.get_meta("d1_gait_phase"))
	var left:=rig.get_bone_pose_rotation(li)
	var right:=rig.get_bone_pose_rotation(ri)
	for tick in 15: await process_frame
	var stationary:=a.position.distance_to(stopped)<0.001 and is_equal_approx(phase,float(a.get_meta("d1_gait_phase")))
	var settled:=left.angle_to(rig.get_bone_pose_rotation(li))<0.003 and right.angle_to(rig.get_bone_pose_rotation(ri))<0.003
	var ok:=travel>0.08 and dl>0.04 and dr>0.02 and stationary and settled
	print("GAIT travel=",travel," leg radians=",Vector2(dl,dr)," stationary=",stationary," settled=",settled," pass=",ok)
	quit(0 if ok else 1)
