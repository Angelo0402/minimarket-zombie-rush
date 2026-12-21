extends SceneTree
## Real gameplay capture PRUEBA: Title -> Play -> district 1, Angelo character
## runs/shoots/flinches in the real wave. Frames to argv[0].
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/angelo_%02d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title.play.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("ANGELO_CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	var has_char: bool = g.player.has_meta("angelo_character")
	var char_id := String(g.player.get_meta("angelo_character_id", "none"))
	g.yaw = 0.0
	g.pitch = -0.10
	g.move_camera()
	for i in 10:
		await process_frame
		shot()
	# Run forward through the real street (real collision via constrain_move).
	for i in 36:
		g.player.position = g.constrain_move(g.player.position, g.player.position + Vector3(0, 0, -0.14))
		g.move_camera()
		await process_frame
		if i % 2 == 0: shot()
	g.fire()
	for i in 12:
		await process_frame
		shot()
	g.flinch(g.player.position + Vector3(0, 0, -2), 8)
	for i in 14:
		await process_frame
		shot()
	print("ANGELO_CAPTURE char=", char_id, " has=", has_char, " frames=", frame_no)
	print("ANGELO_CAPTURE RESULT ", "PASS" if has_char and frame_no > 30 else "FAIL")
	quit(0 if has_char else 1)
