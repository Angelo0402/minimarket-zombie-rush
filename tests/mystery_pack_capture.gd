extends SceneTree
## Real gameplay capture PRUEBA: Title -> Play, open Mystery Box,
## rolling pack previews, Epic sniper reveal, claim and fire.
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/real_%02d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(640, 360)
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
	var b = g.find_child("MysteryBox", true, false)
	g.health = 10000
	g.money = 90
	g.player.position = Vector3(-2.4, 0, -6.6)
	g.yaw = 0.0
	g.pitch = -0.12
	g.move_camera()
	for i in 4:
		await process_frame
		shot()
	# Force Epic ticket through the real purchase path.
	var rng := RandomNumberGenerator.new()
	for seed_value in 10000:
		rng.seed = seed_value
		if b.tier_index(rng.randi_range(1, 10000)) == 4:
			b.roll_rng.seed = seed_value
			break
	b.interact()
	# VM renderer is ~1fps: step the real roll clock, capture each preview.
	for idx in 6:
		b._show_result(idx)
		for i in 3:
			await process_frame
			shot()
	b.roll_elapsed = 4.49
	for i in 30:
		await physics_frame
		if b.state == &"reveal":
			break
	for i in 6:
		await process_frame
		shot()
	var reveal_key: String = b.reward_key
	b.interact()
	for i in 5:
		await process_frame
		shot()
	g.fire_cd = 0.0
	g.fire()
	for i in 8:
		await process_frame
		shot()
	var ok: bool = reveal_key == "sniper" and g.special_weapon == "sniper" and not b.KEYS.has("ray_pistol") and not b.KEYS.has("echo_resonator")
	print("CAPTURE mystery reveal=", reveal_key, " weapon=", g.special_weapon, " frames=", frame_no, " ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
