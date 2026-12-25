extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var tag := "before"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		tag = args[0]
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
	_hide_ui(g)
	var expand = g.get_node_or_null("OpenWorldExpand")
	if tag == "before" and expand:
		expand.visible = false
	var cam := Camera3D.new()
	cam.fov = 62
	cam.current = true
	g.add_child(cam)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	await _shot(cam, Vector3(-16.8, 3.4, 24.0), Vector3(-38.0, 1.4, 28.0), "/opt/cursor/artifacts/map_%s_street.png" % tag)
	if tag == "after":
		if expand:
			expand.visible = true
		await _shot(cam, Vector3(-8.0, 26.0, 8.0), Vector3(-28.0, 1.0, 58.0), "/opt/cursor/artifacts/map_after_wide.png")
		await _shot(cam, Vector3(-40.5, 2.3, 22.0), Vector3(-40.5, 1.5, 48.0), "/opt/cursor/artifacts/map_after_west_close.png")
		await _shot(cam, Vector3(-35.8, 1.9, 29.5), Vector3(-28.6, 2.6, 29.5), "/opt/cursor/artifacts/fx_materials_0104.png")
		await _shot(cam, Vector3(0.4, 1.8, 14.0), Vector3(0.0, 1.2, 26.0), "/opt/cursor/artifacts/fx_dot_05091112.png")
		await _shot(cam, Vector3(-48.6, 2.1, 38.0), Vector3(-53.4, 0.0, 48.0), "/opt/cursor/artifacts/fx_atmosphere_0610.png")
	print("MAP_CAPTURE ", tag)
	quit(0)

func _hide_ui(g: Node) -> void:
	for node in g.find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	for node in g.find_children("*", "Control", true, false):
		(node as Control).visible = false
	for node in g.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		var text := label.text.to_upper()
		if text.contains("SUPPLY") or text.contains("FIRST AID") or text.contains("TAG"):
			label.visible = false

func _shot(cam: Camera3D, from: Vector3, look: Vector3, path: String) -> void:
	cam.global_position = from
	cam.look_at(look, Vector3.UP)
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)
		print("saved ", path)
