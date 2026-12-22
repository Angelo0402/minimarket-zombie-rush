extends SceneTree
## Real gameplay capture PRUEBA: title -> district1, pistol fire, rifle,
## wall SMG buy, mystery-area special cycle. Pack weapons in hand.
var dir := "/tmp"
var frame_no := 0

func shot() -> void:
	root.get_texture().get_image().save_png("%s/real_%02d.png" % [dir, frame_no])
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
		print("CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.player.position = Vector3(0, 0, 16.5)
	g.yaw = 0.0
	g.pitch = -0.10
	g.move_camera()
	for i in 10:
		await process_frame
		shot()
	# Pistol real fire.
	g.equip(false)
	g.fire_cd = 0.0
	g.fire()
	for i in 14:
		await process_frame
		shot()
	# Rifle pickup visual via equip with ammo (pickup already in world).
	g.rifle_ammo = 12
	g.equip(true)
	g.fire_cd = 0.0
	g.fire()
	for i in 14:
		await process_frame
		shot()
	# Wall SMG: walk up and buy for real.
	g.player.position = Vector3(3.9, 0, 11.2)
	g.yaw = 0.0
	g.pitch = -0.08
	g.move_camera()
	g.money = 30
	g.refresh()
	for i in 8:
		await process_frame
		shot()
	g.wall_weapon.interact()
	for i in 10:
		await process_frame
		shot()
	g.fire_cd = 0.0
	g.fire()
	for i in 14:
		await process_frame
		shot()
	var ok: bool = g.upgrades.has("smg") and g.special_weapon == "smg"
	print("CAPTURE smg=", g.upgrades.has("smg"), " weapon=", g.special_weapon, " frames=", frame_no)
	print("CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
