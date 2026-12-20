extends SceneTree
## Gameplay real: interior minimarket (props CC0) -> puerta -> acera noche (barriles/cajas CC0).
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/cc0p_%03d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0:
		dir = out[0]
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title.play.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.health = 100
	g.set_camera_mode(false)
	Engine.time_scale = 0.5
	# Interior: camina pasillo central hacia checkout, zombie de frente.
	g.player.position = Vector3(0.6, 0, 6.8)
	g.yaw = 0.18
	g.pitch = -0.22
	g.spawn_wave_actor("walker", Vector3(-1.6, 0, -3.4), 0)
	g.spawn_wave_actor("runner", Vector3(1.8, 0, -5.2), 1)
	for i in range(50):
		var t := float(i) / 50.0
		g.player.position = Vector3(lerpf(0.6, -1.1, t), 0, lerpf(6.8, -3.6, t))
		g.yaw = lerpf(0.18, 0.42, t)
		g.move_camera()
		await process_frame
		shot()
	# Exterior noche: sale por la puerta hacia barriles/basura de la acera.
	g.player.position = Vector3(0.0, 0, 7.6)
	g.yaw = PI - 0.25
	g.spawn_wave_actor("walker", Vector3(-3.4, 0, 14.6), 2)
	for i in range(50):
		var t := float(i) / 50.0
		g.player.position = Vector3(lerpf(0.0, -2.3, t), 0, lerpf(7.6, 12.6, t))
		g.yaw = lerpf(PI - 0.25, PI + 0.30, t)
		g.move_camera()
		await process_frame
		shot()
	var props: Node = g.get_node_or_null("Cc0Props")
	var count := props.get_child_count() if props else 0
	print("CAPTURE props=", count, " frames=", frame_no)
	var ok := count >= 16 and frame_no >= 100
	print("CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
