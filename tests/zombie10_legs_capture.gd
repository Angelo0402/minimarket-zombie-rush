extends SceneTree
## Real gameplay capture PRUEBA, legs close-up: Title -> Play, director
## spawns walker+runner, lateral knee-height camera follows the walker so
## knee bend, alternating step and stance-foot plant are auditable.
var out := "/tmp/zombie10-legs-frames"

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
	g.player.position = Vector3(0, 0, 16)
	g.wave_queue.assign(["walker", "runner"])
	g.horde_spawned = 0
	g.horde_delay = 0.0
	g.horde_seen_waits = 0
	for i in 10:
		g.update_horde(1.0)
		if g.wave_actors.size() >= 2: break
		await process_frame
	if g.wave_actors.is_empty():
		print("ZOMBIE10_LEGS_CAPTURE FAIL no actors")
		quit(1)
		return
	var spots := [Vector3(-1.6, 0, 11.5), Vector3(1.8, 0, 10.5)]
	for i in mini(2, g.wave_actors.size()):
		g.wave_actors[i].position = spots[i]
	var frames := 0
	for step in 180:
		g.process_wave(1.0 / 30.0)
		var mid: Vector3 = g.wave_actors[0].position
		g.camera.look_at_from_position(
			Vector3(mid.x + 2.6, 0.55, mid.z),
			Vector3(mid.x, 0.45, mid.z), Vector3.UP)
		await RenderingServer.frame_post_draw
		if step % 2 == 0:
			root.get_texture().get_image().save_png("%s/%03d.png" % [out, frames])
			frames += 1
	print("ZOMBIE10_LEGS_CAPTURE frames=", frames, " actors=", g.wave_actors.size())
	quit(0 if frames >= 60 else 1)
