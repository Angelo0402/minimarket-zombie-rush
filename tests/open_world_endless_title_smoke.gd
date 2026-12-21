extends SceneTree
## Native Title -> Play regression. R100 is seeded to keep this a quick boundary test.
var g
var errors: Array[String] = []
func _initialize() -> void:
	call_deferred("run")

func clear_round() -> bool:
	for frame in range(12000):
		for actor in g.wave_actors.duplicate():
			g.hit_wave_enemy(actor,actor.global_position+Vector3.UP,99999)
		if g.wave_cleared or g.wave_delay>0:
			return not g.wave_cleared
		g.process_wave(1.0/30.0)
		if frame%45==0:
			await process_frame
	return false

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for frame in 1000:
		if not g.intro_playing: break
		await process_frame
	if g.intro_playing or g.district!=1 or not g.wave_mode or not g.has_method("is_open_world_run") or not g.is_open_world_run():
		print("FAIL: Title -> Play did not start the open world")
		quit(1)
		return
	if is_instance_valid(g.gate) or g.has_next_district():
		errors.append("Legacy campaign exit still exists in the open-world run")
	for n in range(1,4):
		if g.wave!=n or not await clear_round():
			errors.append("Did not finish actual round %d into an intermission" % n)
			break
		g.process_wave(float(g.wave_delay)+0.01)
	if g.wave!=4 or current_scene!=g or g.district!=1 or g.wave_cleared or g.wave_actors.size()+g.wave_queue.size()==0:
		errors.append("Round four did not continue on the same populated map")
	if is_instance_valid(g.gate) or g.changing_map or is_instance_valid(g.chapter_world):
		errors.append("Legacy exit or chapter travel was active after round three")
	# Fast-forward the round counter only, then use the real clear -> start path.
	g.wave=100
	if not await clear_round():
		errors.append("R100 incorrectly completed the district")
	else:
		g.process_wave(float(g.wave_delay)+0.01)
		if g.wave!=101 or g.wave_actors.size()+g.wave_queue.size()==0 or current_scene!=g or g.district!=1:
			errors.append("Seeded R100 did not advance into playable R101")
	print("Endless-world Title -> Play checks: ", "PASS" if errors.is_empty() else str(errors))
	quit(0 if errors.is_empty() else 1)
