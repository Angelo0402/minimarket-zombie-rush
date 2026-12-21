extends SceneTree
## Real gameplay GIF capture PRUEBA: main.tscn district 1 interior spawn,
## player walks the aisle and fires while wave zombies use real entries.
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/vn_%03d.png" % [dir, frame_no])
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
	for i in range(35): await process_frame
	g.health = 100
	Engine.time_scale = 0.7
	g.stick = Vector2(0.12, -0.48)
	for i in range(150):
		await process_frame
		if i % 25 == 0 and is_instance_valid(g): g.health = 100
		if i == 42: g.stick = Vector2(-0.42, 0.18)
		if i == 82: g.stick = Vector2(0.30, 0.42)
		if i == 118: g.stick = Vector2(0, -0.30)
		if i in [70, 82, 94]:
			g.fire_cd = 0.0
			g.fire()
		if i % 2 == 0: shot()
	g.stick = Vector2.ZERO
	for i in range(20):
		await process_frame
		if i % 2 == 0: shot()
	var entering := 0
	for a in g.wave_actors:
		if a.has_meta("entering_through"): entering += 1
	print("VISUAL2_NIGHT_CAPTURE frames=", frame_no, " actors=", g.wave_actors.size(), " entering=", entering, " player=", g.player.position)
	print("VISUAL2_NIGHT_CAPTURE RESULT ", "PASS" if frame_no > 70 and g.wave_actors.size() > 0 else "FAIL")
	quit(0 if frame_no > 70 else 1)
