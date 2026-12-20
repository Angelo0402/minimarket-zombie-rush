extends SceneTree
const Entry=preload("res://zombie_ground_entry.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.wave=2
	g.spawn_wave_actor("runner",Vector3(0,0,20),0)
	var a:Node3D=g.wave_actors.back()
	var visual:Node3D=a.get_node("QuaterniusZombieVisual")
	var rig:Skeleton3D=visual.runner_rig
	var leg:=rig.find_bone("UpperLeg.L")
	var ok:bool=visual.get_meta("variant")==&"runner" and visual.get_meta("face_details") and visual.get_meta("runner_details") and visual.get_meta("runner_animation_derived") and a.get_meta("hp")==2 and is_equal_approx(float(a.get_meta("speed")),2.52)
	for i in 60:
		Entry.step(a,1.0/60.0)
		await process_frame
	ok=ok and not a.has_meta("entry_elapsed") and visual.current==&"Idle"
	var start:=rig.get_bone_pose_rotation(leg)
	var delta:=0.0
	for i in 20:
		a.position.z+=2.52/60.0
		await process_frame
		delta=maxf(delta,start.angle_to(rig.get_bone_pose_rotation(leg)))
	ok=ok and visual.current==&"Run" and visual.clock>0.0 and delta>0.12
	a.set_meta("attack",0.341)
	var before:int=g.health
	await process_frame
	ok=ok and visual.current==&"Punch" and g.health==before and is_equal_approx(float(a.get_meta("attack")),0.341)
	print("D1 RUNNER RIG ",ok," motion_delta=",delta," clip=",visual.current," hp=",a.get_meta("hp"))
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)
