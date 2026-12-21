extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(25).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	while g.intro_playing or not is_instance_valid(g.player):
		await physics_frame
	var rig: Skeleton3D = g.player.get_node("CharacterSkeleton")
	var bone := rig.find_bone("Forearm_L")
	if bone < 0:
		quit(1); return
	var rest := rig.get_bone_pose_rotation(bone)
	g.pistol_ammo = 1 # Stage the last round, then exercise both real trigger paths.
	g.fire()
	g.fire()
	var rejected: bool = g.pistol_ammo == 0 and float(g.player.get_meta(&"hero_reload_pose_left", 0.0)) == 0.0
	while g.fire_cd > 0.0: await physics_frame
	g.stick = Vector2.UP
	var start: Vector3 = g.player.position
	g.fire()
	var refills := int(g.pistol_ammo == g.PISTOL_CAPACITY)
	var previous: int = g.pistol_ammo
	g.fire()
	var peak := 0.0
	for i in 24:
		await physics_frame
		if g.pistol_ammo > previous: refills += 1
		previous = g.pistol_ammo
		peak = maxf(peak, rest.angle_to(rig.get_bone_pose_rotation(bone)))
	g.stick = Vector2.ZERO
	for i in 50: await physics_frame
	var drift := rest.angle_to(rig.get_bone_pose_rotation(bone))
	var ok: bool = rejected and refills == 1 and g.pistol_ammo == g.PISTOL_CAPACITY and peak > .4 and drift < .025 and g.player.position.distance_to(start) > .1
	print("RELOAD_POSE peak=",peak," drift=",drift," fills=",refills," rejected=",rejected," pass=",ok)
	quit(0 if ok else 1)
