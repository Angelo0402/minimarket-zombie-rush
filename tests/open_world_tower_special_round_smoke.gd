extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	print("FAIL arcade special: ",msg)
	quit(1)
func ride(lift)->bool:
	if not lift.request():return false
	for i in 120:
		await process_frame
		if not lift.riding:return true
	return false
func clear_test_wave(g)->void:
	for a in g.wave_actors.duplicate():
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.
	g.d1_boarded_entry.release_route()
func run()->void:
	seed(177)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing:break
		await process_frame
	var lift=g.tower_lift
	clear_test_wave(g)
	g.wave=5
	g.start_wave()
	g.player.position=Vector3(14.5,0,84)
	if not await ride(lift) or not lift.upstairs:return fail("ascend dog round")
	for i in 320:
		g.yaw+=.035
		g.move_camera()
		await process_frame
		if g.wave_actors.size()>0:break
	if g.wave_actors.is_empty():return fail("dog queue stalled upstairs")
	var dog:Node3D=g.wave_actors[0]
	if not dog.get_meta("firehound",false) or not dog.get_meta(&"tower_arcade_actor",false):return fail("wrong floor/type")
	var id:=dog.get_instance_id()
	g.player.position=Vector3(55.55,0,84)
	if not await ride(lift) or lift.upstairs:return fail("exit dog round")
	if not g.wave_actors.has(dog) or dog.get_instance_id()!=id or dog.get_meta(&"tower_arcade_actor",false):return fail("dog lost on return")
	# Boss must not be spawned in a 3.2m ceiling room. The return stays
	# available and the both queued bosses resume in the street.
	clear_test_wave(g)
	g.wave=11
	g.street_boss_scheduled_round=-1
	g.start_wave()
	g.player.position=Vector3(14.5,0,84)
	if not await ride(lift) or not lift.upstairs:return fail("ascend boss")
	for i in 120:await process_frame
	if g.wave_queue.count("street_boss")!=1 or g.wave_queue.count("street_custodian")!=1:return fail("both boss reservations lost upstairs")
	for a in g.wave_actors:
		if a.get_meta("street_boss",false):return fail("boss clipped upstairs")
	g.player.position=Vector3(55.55,0,84)
	if not await ride(lift) or lift.upstairs:return fail("boss return unavailable")
	for i in 420:
		g.yaw+=.035
		g.move_camera()
		await process_frame
		for a in g.wave_actors:
			if a.get_meta("street_boss",false):
				if a.get_meta(&"tower_arcade_actor",false) or g.wave_queue.has("street_boss"):return fail("boss duplication/floor")
				print("PASS arcade special: dog local, dog retained, boss queues upstairs and resumes street")
				quit(0)
				return
	return fail("boss did not appear after return")
