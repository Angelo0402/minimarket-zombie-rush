extends "res://tests/open_world_endless_title_smoke.gd"
## Exercise the real director. Seed only the counter near special-round boundaries.
func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	var original_player: Node=g.player
	for finished in [1,4,14,9,10]:
		if not await clear_round():
			errors.append("Did not reach clear at %d"%g.wave)
			break
		g.wave=finished
		if g.wave_delay<10.0:
			errors.append("Only %.3f seconds scheduled"%g.wave_delay)
			break
		# Exact binary steps keep boundary checks independent of float drift.
		for step in 79:
			g.process_wave(0.125)
			if g.wave!=finished or not g.wave_queue.is_empty() or not g.wave_actors.is_empty():
				errors.append("Enemies/advance before ten seconds after %d"%finished)
				break
		if not errors.is_empty(): break
		g.process_wave(float(g.wave_delay)+0.001)
		if current_scene!=g or g.player!=original_player or g.wave!=finished+1:
			errors.append("Map/player changed or no advancement after %d"%finished)
			break
		if g.wave in [5,10,15] and g.wave_queue.count("firehound")!=int(g.DOG_COUNTS[g.wave]):
			errors.append("Incorrect dog schedule at %d"%g.wave)
		if g.wave==11 and (g.wave_queue.count("street_boss")!=1 or g.wave_queue.count("street_custodian")!=1):
			errors.append("Lost a round 11 boss")
	print("Open world intermission: ", "PASS" if errors.is_empty() else str(errors))
	quit(0 if errors.is_empty() else 1)
