extends SceneTree
## Real partida (district 1, wave mode) shoulder-cam capture: street -> door/windows.
## Asserts the night-arte layer exists; saves PNGs to user arg dir (default /tmp).
var dir := "/tmp"
var frame_no := 0

func shot(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/night_arte_%s_%03d.png" % [dir, tag, frame_no])
	frame_no += 1

func _initialize() -> void:
	root.size = Vector2i(960, 444)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g: Node = current_scene
	for i in range(40):
		await process_frame
	g.health = 100
	# Shoulder view from the wet street toward door + windows (zombies enter there).
	g.player.position = Vector3(2.4, 0, 16.4)
	g.yaw = 0.18
	g.pitch = -0.16
	g.move_camera()
	for i in range(50):
		await process_frame
		if i % 10 == 0: shot("street")
	# Step closer to the OPEN window, still real gameplay camera.
	g.player.position = Vector3(-1.6, 0, 13.6)
	g.yaw = -0.22
	g.pitch = -0.10
	g.move_camera()
	for i in range(30):
		await process_frame
		if i % 10 == 0: shot("window")
	var look: Node = g.get_node_or_null("StreetWetLook")
	var rain: Node = look.get_node_or_null("StreetRain") if look else null
	var sign: Node = look.get_node_or_null("OpenNeon") if look else null
	var ok := look != null and rain != null and sign != null
	print("NIGHT_ARTE ", "PASS" if ok else "FAIL", " frames=", frame_no,
		" rain=", rain != null, " open_neon=", sign != null,
		" actors=", g.wave_actors.size())
	quit(0 if ok else 1)
