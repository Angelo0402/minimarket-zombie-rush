extends SceneTree
## Real scenes only: co-op lobby (cycle 5 outfits, 2nd seat, Ready pose)
## -> district 1 gameplay (player walks, zombies enter through door/windows).
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/int_%03d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(960, 444)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")
func run() -> void:
	set_meta("coop_from_menu", true)
	var lobby: Node = (load("res://coop/coop_lobby.tscn") as PackedScene).instantiate()
	root.add_child(lobby)
	current_scene = lobby
	for i in range(8):
		await process_frame
		shot()
	lobby.session.join(2, "hero_b", 2)
	lobby._refresh()
	for preset in range(5):
		lobby.my_preset = preset
		lobby.session.set_look(1, "hero_a", preset)
		lobby._refresh()
		for i in range(7):
			await process_frame
			shot()
	lobby.session.set_ready(1, true)
	lobby.session.set_ready(2, true)
	lobby._refresh()
	for i in range(14):
		await process_frame
		shot()
	# Into real gameplay.
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g: Node = current_scene
	for i in range(30):
		await process_frame
	Engine.time_scale = 0.55
	g.health = 100
	g.player.position = Vector3(2.6, 0, 15.6)
	g.yaw = 0.25
	g.pitch = -0.30
	g.move_camera()
	g.stick = Vector2(0, -0.55)
	for i in range(80):
		await process_frame
		shot()
	g.stick = Vector2.ZERO
	for i in range(10):
		await process_frame
		shot()
	var entering := 0
	for a in g.wave_actors:
		if a.has_meta("entering_through"): entering += 1
	print("CAPTURE frames=", frame_no, " actors=", g.wave_actors.size(), " entering_left=", entering)
	print("CAPTURE RESULT ", "PASS" if frame_no > 120 and g.wave_actors.size() > 0 else "FAIL")
	quit(0 if frame_no > 120 else 1)
