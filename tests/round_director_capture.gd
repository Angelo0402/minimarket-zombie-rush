extends SceneTree
## Real gameplay capture PRUEBA (Angelo rule: no isolated fixtures).
## Title -> Play -> real district 1 wave, throw grenade (2->1),
## next wave start refills to 2 in the same real game, throw again.
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/round_%02d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title.play.pressed.emit()
	var g: Node = null
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("CAPTURE FAIL launch")
		quit(1)
		return
	# Wait out the real intro, real wave running.
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.yaw = 0.0
	g.pitch = -0.10
	g.move_camera()
	for i in 12:
		await process_frame
		shot()
	var start_count: int = g.grenades
	g.throw_grenade()
	for i in 30:
		await process_frame
		shot()
	var after_throw: int = g.grenades
	# Real next-wave entry refills to 2.
	g.wave = 2
	g.start_wave()
	g.refresh()
	for i in 16:
		await process_frame
		shot()
	var after_wave: int = g.grenades
	g.throw_grenade()
	for i in 24:
		await process_frame
		shot()
	for i in 36:
		g.yaw += TAU/36.0
		g.move_camera()
		await process_frame
		shot()
	print("CAPTURE actors=", g.wave_actors.size(), " queue=", g.wave_queue.size())
	print("CAPTURE start=", start_count, " after_throw=", after_throw,
		" after_wave2=", after_wave, " final=", g.grenades,
		" blasts=", g.fx.blasts, " frames=", frame_no)
	var ok: bool = start_count == 2 and after_throw == 1 and after_wave == 2 and g.grenades == 1
	print("CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
