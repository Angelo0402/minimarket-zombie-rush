extends SceneTree
## Fast strafe foot slide and standing turn-in-place.

const Chars := preload("res://characters/angelo/angelo_characters.gd")
const SLIDE_LIMIT := 0.70

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var failures: Array[String] = []
	var root_node: Node3D = Chars.spawn("operator_sand")
	get_root().add_child(root_node)
	await process_frame
	var anim: AnimationPlayer = Chars._find_anim(root_node)
	for clip in ["strafe_run_left", "strafe_run_right", "strafe_sprint_left", "strafe_sprint_right",
			"backpedal_run", "walk_backward", "run_backward", "turn_left", "turn_right"]:
		if not anim.has_animation(clip):
			failures.append("missing %s" % clip)
	root_node.queue_free()
	await process_frame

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
	g.player.rotation.y = 0.0
	g.stick = Vector2(1, 0)
	g.touch_id = 0
	var live: Node = g.player.get_meta("angelo_character")
	var skel: Skeleton3D = Chars.skeleton_of(live)
	var live_anim: AnimationPlayer = Chars._find_anim(live)
	var slides: Array[float] = []
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var have := false
	for i in 40:
		g._process(1.0 / 60.0)
		skel.force_update_all_bone_transforms()
		var lp := skel.to_global(skel.get_bone_global_pose(skel.find_bone("foot_l")).origin)
		var rp := skel.to_global(skel.get_bone_global_pose(skel.find_bone("foot_r")).origin)
		if have and i > 10:
			var stance_l := lp.y <= rp.y
			var prev := prev_l if stance_l else prev_r
			var now := lp if stance_l else rp
			if now.y < 0.14:
				slides.append(Vector2(now.x - prev.x, now.z - prev.z).length() * 60.0)
		prev_l = lp
		prev_r = rp
		have = true
	var avg := 0.0
	var peak := 0.0
	for s in slides:
		avg += s
		peak = maxf(peak, s)
	if slides.size() > 0:
		avg /= float(slides.size())
	var strafe_clip := String(live_anim.current_animation)
	if strafe_clip not in ["strafe_run_right", "strafe_sprint_right"]:
		failures.append("live strafe clip %s" % strafe_clip)
	if avg > SLIDE_LIMIT:
		failures.append("strafe slide %.2f" % avg)

	g.stick = Vector2.ZERO
	g.touch_id = -1
	for i in 16:
		g._process(1.0 / 60.0)
	var yaw0: float = g.player.rotation.y
	var saw_turn := false
	var turn_clip := ""
	for i in 28:
		g.yaw = lerpf(0.0, PI * 0.5, float(i + 1) / 28.0)
		g._process(1.0 / 60.0)
		turn_clip = String(live_anim.current_animation)
		if turn_clip in ["turn_left", "turn_right"]:
			saw_turn = true
	var turned := absf(wrapf(g.player.rotation.y - yaw0, -PI, PI))
	if not saw_turn:
		failures.append("turn-in-place did not trigger clip=%s" % turn_clip)
	if turned < 0.45:
		failures.append("standing turn only %.2f rad" % turned)
	print("STRAFE_TURN_SMOKE ", "PASS" if failures.is_empty() else "FAIL", " ", failures,
		" clip=", strafe_clip, " slide=", snappedf(avg, 0.01), " peak=", snappedf(peak, 0.01),
		" turn=", turn_clip, " yaw=", snappedf(turned, 0.01))
	quit(0 if failures.is_empty() else 1)
