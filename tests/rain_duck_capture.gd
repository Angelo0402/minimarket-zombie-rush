extends SceneTree
## Real gameplay capture PRUEBA (bloque4 Feel): Night District scene, rain
## loop playing on World SFX, pistol fired through main.fire(); asserts the
## rain volume dips by the preset duck_db under the shot and recovers.
## Non-headless (Xvfb): godot --path . --script res://tests/rain_duck_capture.gd -- <outdir>
var dir := "/tmp"
var frame_no := 0


func shot() -> void:
	root.get_texture().get_image().save_png("%s/rain_%02d.png" % [dir, frame_no])
	frame_no += 1


func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0:
		dir = out[0]
	call_deferred("run")


func run() -> void:
	var g: Node = (load("res://levels/night_district.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	for i in range(600):
		if is_instance_valid(g.get("rain_duck")) and not g.intro_playing:
			break
		await process_frame
	var rd: Node = g.get("rain_duck")
	if not is_instance_valid(rd):
		print("RAIN_DUCK FAIL no rain_duck (night_district=", g.night_district, ")")
		quit(1)
		return
	# Let the scene settle; park the horde behind the camera like muzzle capture.
	for i in range(30):
		await process_frame
	for actor in g.wave_actors:
		if is_instance_valid(actor):
			actor.position = Vector3(-6, 0, 19)
	if is_instance_valid(g.enemy):
		g.enemy.position = Vector3(-6, 0, 19)
	var base_db: float = rd.base_db
	var before_db: float = rd.player.volume_db
	var playing: bool = rd.player.playing
	var bus: StringName = rd.player.bus
	var loop_on: bool = rd.player.stream != null and rd.player.stream.loop
	for i in range(8):
		await process_frame
		shot()
	# Fire real pistol rounds; sample rain volume through the duck envelope.
	var min_db := before_db
	for s in range(3):
		g.fire_cd = 0.0
		g.fire()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < (1600 if s == 2 else 700):
			min_db = minf(min_db, rd.player.volume_db)
			await process_frame
			shot()
	# Slow Xvfb frames: wait by frames, not wall clock, for release to finish.
	for i in range(60):
		if absf(rd.player.volume_db - base_db) < 0.6:
			break
		await process_frame
		shot()
	var recovered_db: float = rd.player.volume_db
	var ok: bool = playing and loop_on and bus == &"World SFX" \
		and is_equal_approx(base_db, -16.0) and absf(before_db - base_db) < 0.6 \
		and min_db <= base_db + rd.duck_db + 0.4 \
		and absf(recovered_db - base_db) < 0.6 and rd.duck_count >= 3
	print("RAIN_DUCK playing=", playing, " loop=", loop_on, " bus=", bus,
		" base_db=", base_db, " before=", snappedf(before_db, 0.01),
		" min_ducked=", snappedf(min_db, 0.01), " duck_db=", rd.duck_db,
		" recovered=", snappedf(recovered_db, 0.01),
		" ducks=", rd.duck_count, " frames=", frame_no)
	print("RAIN_DUCK RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
