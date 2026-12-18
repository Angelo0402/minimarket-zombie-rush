extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	for actor in g.wave_actors:
		actor.free()
	g.wave_actors.clear()
	g.player.position=Vector3(0,0,16.1)
	g.move_camera()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../route-entrada.png")
	g.player.position=Vector3(12.95,0,23.55)
	g.yaw=0.04
	g.pitch=-0.04
	g.move_camera()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../route-paso.png")
	quit()
