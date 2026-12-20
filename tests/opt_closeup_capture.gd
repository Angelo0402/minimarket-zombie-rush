extends SceneTree
## Real gameplay close-up: title -> district, GLB zombies walk up close to camera. PRUEBA.
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/close_%03d.png" % [dir, frame_no])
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
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("CLOSEUP FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.health = 100000
	g.set_camera_mode(false)
	Engine.time_scale = 0.35
	g.player.position = Vector3(-7.0, 0, 19.5)
	g.yaw = -1.35
	g.pitch = -0.18
	g.move_camera()
	var fwd: Vector3 = -g.player.global_transform.basis.z
	var kinds := ["walker", "runner", "brute"]
	for i in range(3):
		g.spawn_wave_actor(kinds[i], g.player.position + fwd * (3.2 + float(i) * 0.9) + Vector3(float(i - 1) * 1.35, 0, 0), i)
	var models := 0
	for a in g.wave_actors:
		if a.has_node("Body") and a.get_node("Body").find_child("AnimationPlayer", true, false):
			models += 1
	for i in range(110):
		await process_frame
		shot()
	print("CLOSEUP models=", models, " frames=", frame_no)
	var ok := models >= 3 and frame_no >= 110
	print("CLOSEUP RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
