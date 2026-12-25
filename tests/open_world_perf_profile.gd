extends SceneTree
## Same-scene night open-world profile. Not a Galaxy FPS claim.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game = current_scene
	for i in range(900):
		if not game.intro_playing:
			break
		await process_frame
	game.player.position = Vector3(0, 0, 16)
	game.yaw = 0.0
	game.pitch = -0.08
	if game.has_method("move_camera"):
		game.move_camera()
	for i in range(20):
		await process_frame
	var samples: Array[float] = []
	var draws: Array[int] = []
	var objects: Array[int] = []
	var nodes: Array[int] = []
	for i in range(90):
		var t0 := Time.get_ticks_usec()
		await process_frame
		samples.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		objects.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
		nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	samples.sort()
	var avg := 0.0
	for s in samples:
		avg += s
	avg /= float(samples.size())
	var process_users := _count_process(game)
	print("PERF_PROCESS ", _process_names(game))
	print("PERF_PROFILE scene=open_world frames=", samples.size(),
		" avg_ms=", snappedf(avg, 0.01),
		" p50_ms=", snappedf(samples[samples.size() / 2], 0.01),
		" p95_ms=", snappedf(samples[int(samples.size() * 0.95)], 0.01),
		" draw_avg=", _avg_i(draws),
		" objects_avg=", _avg_i(objects),
		" nodes=", nodes.back(),
		" process_nodes=", process_users,
		" actors=", game.wave_actors.size(),
		" renderer=", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	quit(0)

func _avg_i(values: Array[int]) -> int:
	var total := 0
	for v in values:
		total += v
	return int(round(float(total) / float(maxi(1, values.size()))))

func _process_names(root_node: Node) -> String:
	var names: PackedStringArray = []
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.is_processing() or node.is_physics_processing():
			names.append(str(node.get_path()))
		for child in node.get_children():
			stack.append(child)
	if root:
		for child in root.get_children():
			if child != root_node and (child.is_processing() or child.is_physics_processing()):
				names.append(str(child.get_path()))
	return ",".join(names)

func _count_process(root_node: Node) -> int:
	var count := 0
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.is_processing() or node.is_physics_processing():
			count += 1
		for child in node.get_children():
			stack.append(child)
	if root:
		for child in root.get_children():
			if child != root_node and (child.is_processing() or child.is_physics_processing()):
				count += 1
	return count
