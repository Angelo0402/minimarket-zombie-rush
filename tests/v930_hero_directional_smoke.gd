extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	create_timer(35.0).timeout.connect(func(): push_error("Directional gameplay timeout"); quit(1))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for tick in 240:
		if not g.intro_playing and is_instance_valid(g.player):
			break
		await physics_frame
	var rig: Skeleton3D = g.player.get_node("CharacterSkeleton")
	var ids: Array[int] = []
	for bone in ["Leg_L","Leg_R","Shin_L","Shin_R"]:
		ids.append(rig.find_bone(bone))
	if ids.has(-1):
		push_error("Missing gameplay leg or knee"); quit(1); return
	var ok: bool = g.district == 1
	g.yaw = 0.48
	var displacements: Array[Vector3] = []
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
		var before: Vector3 = g.player.global_position
		var baseline: Array[Quaternion] = []
		for id in ids:
			baseline.append(rig.get_bone_pose_rotation(id))
		var signed_stride := 0.0
		var samples := 0
		var peaks := [0.0,0.0,0.0,0.0]
		var axis_peak := Vector2.ZERO
		g.stick = axis
		for tick in 22:
			await physics_frame
			var phase: float = g.player.get_meta("hero_phase",0.0)
			if tick>4 and absf(sin(phase))>0.45:
				var hip := rig.get_bone_pose_rotation(ids[0]).get_euler()
				signed_stride += (hip.x if axis.x==0 else hip.z) * signf(sin(phase))
				samples += 1
			for j in ids.size():
				peaks[j] = maxf(peaks[j],baseline[j].angle_to(rig.get_bone_pose_rotation(ids[j])))
			var angles := rig.get_bone_pose_rotation(ids[0]).get_euler()
			axis_peak.x = maxf(axis_peak.x,absf(angles.x))
			axis_peak.y = maxf(axis_peak.y,absf(angles.z))
		var forward_axis := absf(axis.y) > 0.5
		ok = ok and (axis_peak.x > 0.08 and axis_peak.y < 0.45*axis_peak.x if forward_axis else axis_peak.y > 0.08 and axis_peak.x < 0.45*axis_peak.y)
		var shift: Vector3 = g.player.global_position-before
		displacements.append(shift)
		var expected_sign: float = -axis.y if axis.x==0 else axis.x
		ok = ok and samples>0 and signed_stride*expected_sign>0.035*samples
		ok = ok and shift.length()>0.12 and peaks.min()>0.02
		g.stick = Vector2.ZERO
		for tick in 32:
			await physics_frame
		var rest: Vector3 = g.player.global_position
		var stopped: Array[Quaternion] = []
		for id in ids:
			stopped.append(rig.get_bone_pose_rotation(id))
		for tick in 8:
			await physics_frame
		var drift := 0.0
		for j in ids.size():
			drift=maxf(drift,stopped[j].angle_to(rig.get_bone_pose_rotation(ids[j])))
		ok = ok and drift<0.045 and rest.distance_to(g.player.global_position)<0.02
		print("HERO_DIRECTION axis=",axis," shift=",shift," angle_xz=",axis_peak," articulation=",peaks," signed_stride=",signed_stride," samples=",samples," idle_drift=",drift)
	ok = ok and displacements[0].normalized().dot(displacements[1].normalized()) < -0.8
	ok = ok and displacements[2].normalized().dot(displacements[3].normalized()) < -0.8
	ok = ok and absf(displacements[0].normalized().dot(displacements[2].normalized())) < 0.35
	print("HERO_DIRECTION pass=",ok)
	quit(0 if ok else 1)
