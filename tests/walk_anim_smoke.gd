extends SceneTree
## Locomotion check: speed-matched Operator playback, strafe side, live walk/stop.

const Chars := preload("res://characters/angelo/angelo_characters.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var failures: Array[String] = []
	var root_node: Node3D = Chars.spawn("operator_sand")
	get_root().add_child(root_node)
	await process_frame
	var anim: AnimationPlayer = Chars._find_anim(root_node)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var walk := Chars.drive(root_node, 1.5, false, false, false, false, false, 0.0, 0.016)
	if walk != "walk_forward":
		failures.append("walk clip %s" % walk)
	if anim.speed_scale < 1.15 or anim.speed_scale > 1.40:
		failures.append("walk speed_scale %.2f" % anim.speed_scale)
	anim.seek(0.0, true)
	anim.advance(0.20)
	if anim.current_animation_position < 0.22:
		failures.append("manual walk advance %.3f ignored speed_scale" % anim.current_animation_position)

	var run := ""
	for i in 8:
		run = Chars.drive(root_node, 3.75, false, false, false, false, false, 0.0, 0.05)
	if run != "run_forward":
		failures.append("run clip %s" % run)
	if anim.speed_scale < 1.45 or anim.speed_scale > 1.75:
		failures.append("run speed_scale %.2f" % anim.speed_scale)

	var left := Chars.drive(root_node, 1.6, true, false, false, false, false, -1.0, 0.05)
	if left != "walk_strafe_left":
		failures.append("left strafe %s" % left)
	var right := Chars.drive(root_node, 1.6, true, false, false, false, false, 1.0, 0.05)
	if right != "walk_strafe_right":
		failures.append("right strafe %s" % right)
	for i in 6:
		Chars.drive(root_node, 0.7, true, false, false, false, false, 1.0, 0.05)
	if anim.current_animation != "strafe_right" or anim.speed_scale < 1.20:
		failures.append("strafe speed_scale %.2f clip %s" % [anim.speed_scale, anim.current_animation])
	var fast := ""
	for i in 6:
		fast = Chars.drive(root_node, 3.75, true, false, false, false, false, 1.0, 0.05)
	if fast != "strafe_run_right":
		failures.append("fast strafe %s" % fast)
	var back := Chars.drive(root_node, 3.75, false, false, false, false, false, 0.0, 0.05, -1.0)
	if back != "backpedal_run":
		failures.append("backpedal %s" % back)
	for i in 8:
		Chars.drive(root_node, 0.0, false, false, false, false, false, 0.0, 0.05)
	var turn := Chars.drive(root_node, 0.0, false, false, false, false, false, 0.0, 0.05, 1.0, 1.0)
	if turn != "turn_left":
		failures.append("turn clip %s" % turn)

	for i in 10:
		Chars.drive(root_node, 0.0, false, false, false, false, false, 0.0, 0.05)
	if String(anim.current_animation) not in ["aim_idle", "idle"]:
		failures.append("decel clip %s" % anim.current_animation)
	root_node.queue_free()

	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.set_process(false)
	g.player.position = Vector3(0, 0, 18)
	g.yaw = 0.0
	var start: Vector3 = g.player.position
	g.stick = Vector2(0, 1)
	g.touch_id = 0
	var peak_bob := 0.0
	for i in 18:
		g._process(1.0 / 60.0)
		peak_bob = maxf(peak_bob, absf(float(g.player.get_meta("angelo_character").get_meta("loco_bob", 0.0))))
	var moved: float = start.distance_to(g.player.position)
	var live: Node = g.player.get_meta("angelo_character")
	var live_anim: AnimationPlayer = Chars._find_anim(live)
	var clip := String(live_anim.current_animation)
	if moved < 0.35:
		failures.append("live walk moved %.2f" % moved)
	if clip not in ["walk_forward", "run_forward"]:
		failures.append("live clip %s" % clip)
	if live_anim.speed_scale < 1.20:
		failures.append("live speed_scale %.2f" % live_anim.speed_scale)
	if peak_bob < 0.004:
		failures.append("live step bob %.4f" % peak_bob)
	var live_scale := live_anim.speed_scale
	g.stick = Vector2.ZERO
	g.touch_id = -1
	for i in 24:
		g._process(1.0 / 60.0)
	if g.player.position.distance_to(g.constrain_move(g.player.position, g.player.position)) > 0.05:
		failures.append("stop left the player sliding")
	var stopped_clip := String(live_anim.current_animation)
	if stopped_clip not in ["aim_idle", "idle"]:
		failures.append("stop clip %s" % stopped_clip)
	print("WALK_ANIM_SMOKE ", "PASS" if failures.is_empty() else "FAIL", " ", failures,
		" walk=", walk, " run=", run, " live=", clip, " scale=", snappedf(live_scale, 0.01),
		" moved=", snappedf(moved, 0.01), " bob=", snappedf(peak_bob, 0.003))
	quit(0 if failures.is_empty() else 1)
