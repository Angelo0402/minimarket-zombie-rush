extends SceneTree
## Real scenes only: co-op lobby (default foto look) -> district 1 interior
## photo angle (shelves left, coolers right, OPEN/door ahead), player walks
## with shoulder camera while zombies enter. Angelo 2026-12-21 humano foto.
var dir := "/tmp"
var frame_no := 0

func shot() -> void:
	root.get_texture().get_image().save_png("%s/h2_%03d.png" % [dir, frame_no])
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
	lobby.session.set_look(1, "hero_a", 0)
	lobby.my_character = "hero_a"
	lobby.my_preset = 0
	lobby._refresh()
	for i in range(36):
		await process_frame
		if i % 2 == 0: shot()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g: Node = current_scene
	for i in range(40):
		await process_frame
	g.health = 100
	g.player.position = Vector3(1.15, 0, -2.2)
	g.yaw = PI - 0.10
	g.pitch = -0.05
	g.move_camera()
	g.stick = Vector2(0, -0.45)
	for i in range(150):
		await process_frame
		if i % 3 == 0: shot()
	g.stick = Vector2.ZERO
	for i in range(30):
		await process_frame
		if i % 3 == 0: shot()
	print("H2CAPTURE frames=", frame_no, " actors=", g.wave_actors.size(),
		" player_pos=", g.player.position)
	print("H2CAPTURE RESULT ", "PASS" if frame_no > 60 and g.wave_actors.size() > 0 else "FAIL")
	quit(0 if frame_no > 60 else 1)
