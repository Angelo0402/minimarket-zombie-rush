extends SceneTree
## Real gameplay capture PRUEBA: Title -> Play, director spawns walker+runner
## (zombie10 loose/knee clips), they pursue and attack the player.
var out := "/tmp/zombie10-anims-frames"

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
		print("ZOMBIE10_CAPTURE FAIL no actors")
		quit(1)
		return
	# Place spawned actors in view; director/motion still drives them.
	var spots := [Vector3(-1.6, 0, 11.5), Vector3(1.8, 0, 10.5)]
	for i in mini(2, g.wave_actors.size()):
		g.wave_actors[i].position = spots[i]
	var attacked := false
	var frames := 0
	for step in 150:
		g.process_wave(1.0 / 30.0)
		for a in g.wave_actors:
			if float(a.get_meta("attack", -1.0)) >= 0.0: attacked = true
		var mid: Vector3 = g.wave_actors[0].position
		g.camera.look_at_from_position(
			Vector3(mid.x + 3.4, 1.7, mid.z + 4.6),
			Vector3(mid.x, 0.85, mid.z), Vector3.UP)
		await RenderingServer.frame_post_draw
		if step % 2 == 0:
			root.get_texture().get_image().save_png("%s/%03d.png" % [out, frames])
			frames += 1
	print("ZOMBIE10_CAPTURE frames=", frames, " actors=", g.wave_actors.size(),
		" attacked=", attacked, " models=",
		g.wave_actors.map(func(a): return a.get_meta("walker_model_path", "?")))
	quit(0 if frames >= 60 else 1)
