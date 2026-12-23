extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for i in n: await process_frame

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 1100:
		if not g.intro_playing and is_instance_valid(g.d1_boarded_entry.actor): break
		await process_frame
	var w = g.d1_boarded_entry
	var walker = w.actor
	g.player.position = Vector3(-2.5,0,4)
	for i in 600:
		if w.actor != walker: break
		await process_frame
	var ok: bool = is_instance_valid(walker) and g.wave_actors.has(walker) and w.boards == 0 and not w.crossing and walker.position.z < w.CENTER.z
	# Isolate the live input test from unrelated attacks after the natural crossing.
	g.set_process(false)
	g.player.position = Vector3(-3.9,0,8)
	var money: int = g.money
	w.repair_button.pressed.emit()
	ok = ok and not w.try_repair()
	await frames(520)
	ok = ok and w.boards == 5 and g.money == money+50 and w.nail_cue_count == 20 and not w.try_repair()
	for i in 3: w.tear_board()
	money = g.money
	var nails: int = w.nail_cue_count
	for mode in ["range","pause","death","crossing"]:
		w.repair_button.pressed.emit()
		await frames(6)
		match mode:
			"range": g.player.position = Vector3.ZERO
			"pause": paused = true
			"death": g.health = 0
			"crossing": w.set_crossing(true)
		await frames(3)
		g.player.position = Vector3(-3.9,0,8)
		paused = false
		g.health = 100
		w.set_crossing(false)
		await frames(110)
		ok = ok and w.boards == 2 and g.money == money and not w.repair_sequence
	nails = w.nail_cue_count
	w.repair_button.pressed.emit()
	await frames(330)
	ok = ok and w.boards == 5 and g.money == money+30 and w.nail_cue_count == nails+12
	print("ONE_TAP_REPAIR route/5 boards/cancel x4/3 boards: ",ok," boards=",w.boards," delta=",g.money-money," nails=",w.nail_cue_count-nails)
	quit(0 if ok else 1)
