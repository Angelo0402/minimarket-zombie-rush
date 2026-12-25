extends SceneTree
## Night open-world draw/object sample. Not a Galaxy FPS claim.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(8):
		await process_frame
	if "intro_playing" in game:
		game.intro_playing = false
	if "player" in game and game.player:
		game.player.position = Vector3(-40.5, 0, 30.0)
	if game.has_method("move_camera"):
		game.yaw = 0.0
		game.pitch = -0.08
		game.move_camera()
	for i in range(10):
		await process_frame
	var draws: Array[int] = []
	var objects: Array[int] = []
	var samples: Array[float] = []
	for i in range(30):
		var t0 := Time.get_ticks_usec()
		await process_frame
		samples.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		objects.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	samples.sort()
	var avg := 0.0
	for s in samples:
		avg += s
	avg /= float(samples.size())
	var profile := "balanced"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gfx="):
			profile = a.trim_prefix("--gfx=")
	print("MAP_EXPAND_PERF profile=", profile,
		" avg_ms=", snappedf(avg, 0.01),
		" p50_ms=", snappedf(samples[samples.size() / 2], 0.01),
		" draw_avg=", _avg(draws),
		" objects_avg=", _avg(objects),
		" nodes=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		" renderer=", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	quit(0)

func _avg(values: Array[int]) -> int:
	var total := 0
	for v in values:
		total += v
	return int(round(float(total) / float(maxi(1, values.size()))))
