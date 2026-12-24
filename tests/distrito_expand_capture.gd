extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	for i in range(12):
		await process_frame
	if g.has_node("DistritoSwarm"):
		for i in range(20):
			g.get_node("DistritoSwarm")._process(0.05)
	g.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 62
	cam.far = 480
	cam.current = true
	g.add_child(cam)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var focus := Vector3(-28, 0, 55)
	if g.has_node("DistritoSwarm"):
		var live: Array = g.get_node("DistritoSwarm").shootable()
		if not live.is_empty():
			focus = live[0].position
	await _shot(cam, focus + Vector3(1.2, 1.7, 4.0), focus + Vector3(0, 1.15, 0), "/opt/cursor/artifacts/distrito_expand_near.png")
	await _shot(cam, focus + Vector3(10, 4.5, 14), focus + Vector3(0, 1.5, 0), "/opt/cursor/artifacts/distrito_expand_mid.png")
	await _shot(cam, Vector3(62, 24, 108), Vector3(0, 5, 55), "/opt/cursor/artifacts/distrito_expand_far.png")
	print("DISTRITO_EXPAND_CAPTURE done")
	quit(0)

func _shot(cam: Camera3D, from: Vector3, look: Vector3, path: String) -> void:
	cam.global_position = from
	cam.look_at(look, Vector3.UP)
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)
		print("saved ", path)
