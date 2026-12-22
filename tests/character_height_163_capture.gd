extends SceneTree
## Real gameplay capture PRUEBA: player character 1.63 m beside zombie10
## 1.63 m, Title -> Play, director spawns walker, both walk toward camera.
var out := "/tmp/char163-frames"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.player.position = Vector3(-1.1, 0, 14)
	g.player.rotation.y = 0.0
	g.wave_queue.assign(["walker"])
	g.horde_spawned = 0
	g.horde_delay = 0.0
	g.horde_seen_waits = 0
	for i in 10:
		g.update_horde(1.0)
		if g.wave_actors.size() >= 1: break
		await process_frame
	if g.wave_actors.is_empty():
		print("CHAR163_CAPTURE FAIL no actors")
		quit(1)
		return
	g.wave_actors[0].position = Vector3(1.1, 0, 11)
	var frames := 0
	for step in 150:
		g.process_wave(1.0 / 30.0)
		g.player.position.z -= 1.6 / 30.0
		if g.player.has_meta("angelo_character"):
			preload("res://characters/angelo/angelo_characters.gd").drive(
				g.player.get_meta("angelo_character"), 1.6, false, false, false, false, false)
		g.move_camera(1.0 / 30.0)
		await RenderingServer.frame_post_draw
		if step % 2 == 0:
			root.get_texture().get_image().save_png("%s/%03d.png" % [out, frames])
			frames += 1
	print("CHAR163_CAPTURE frames=", frames, " char=", g.player.get_meta("angelo_character_id", "none"))
	quit(0 if frames >= 60 else 1)
