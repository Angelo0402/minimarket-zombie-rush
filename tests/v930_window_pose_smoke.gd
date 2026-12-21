extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var frames := 0
	while g.intro_playing and frames < 1000:
		await process_frame
		frames += 1
	var window: Node3D = g.d1_boarded_entry
	if not window:
		print("ENTRY FAIL no D1 window")
		quit(1)
		return
	var actor: Node3D = window.actor
	frames = 0
	while not is_instance_valid(actor) and frames < 120:
		await process_frame
		frames += 1
		actor=window.actor
	if not is_instance_valid(actor):
		print("ENTRY FAIL no ordinary opener route; wave=",g.wave," live=",g.wave_actors.size()," site=",window.START," site_clear=",g.horde_site_clear(window.START))
		quit(1)
		return
	var rig: Skeleton3D = actor.get_node("CharacterSkeleton")
	var names := ["Arm_L","Arm_R","Leg_L","Leg_R"]
	var first := {}
	var excursions := [0.0,0.0,0.0,0.0]
	var samples := 0
	var braced := false
	var lead := false
	var trail := false
	var safe := true
	var wave: int = g.wave
	g.player.position = Vector3(-2.5,0,4.0)
	for frame in 520:
		await process_frame
		if window.actor != actor:
			break
		if not bool(actor.get_meta(&"d1_window_crossing",false)):
			continue
		samples += 1
		var t:float = window.beat / window.CLIMB_TIME
		if t > 0.25 and t < 0.52:
			braced = braced or (absf(actor.get_node("Body/ArmL").rotation.x+1.51)<0.02 and absf(actor.get_node("Body/ArmR").rotation.x+1.25)<0.02)
		if t > 0.42 and t < 0.52:
			lead = lead or absf(actor.get_node("LegL").rotation.x+0.97)<0.02
		if t > 0.65 and t < 0.72:
			trail = trail or absf(actor.get_node("LegR").rotation.x+0.78)<0.02
		safe = safe and window.boards == 0 and float(actor.get_meta("attack")) < 0.0
		for i in names.size():
			var rot := rig.get_bone_pose_rotation(rig.find_bone(names[i]))
			if not first.has(i):
				first[i] = rot
			excursions[i] = maxf(excursions[i], rot.angle_to(first[i]))
	var released: bool = window.actor != actor and not actor.has_meta(&"d1_window_crossing") and actor.position.distance_to(window.INSIDE) < 0.08 and g.wave == wave and g.wave_actors.count(actor)==1
	var ok: bool = braced and lead and trail and samples > 10 and safe and released and excursions.min() > 0.08
	print("WINDOW POSE frames=",samples," limb excursions(rad)=",excursions," protected=",safe," release=",released," pass=",ok)
	quit(0 if ok else 1)
