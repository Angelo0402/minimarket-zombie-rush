extends SceneTree
## Bloque8 Arte real-flow capture: title menu (gold PLAY) -> PLAY -> street
## gameplay with zombies -> pause card -> wardrobe (slot/style/swatch/turn)
## -> back -> resume -> fire. No fixtures, real scenes only. Xvfb:
## godot --path . --script res://tests/arte_b8_capture.gd -- <outdir>
var dir := "/tmp"
var frame_no := 0

func shot() -> void:
	root.get_texture().get_image().save_png("%s/b8_%03d.png" % [dir, frame_no])
	frame_no += 1

func hold(n: int) -> void:
	for i in range(n):
		await process_frame
		shot()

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
	await hold(22) # title menu, gold PLAY
	title.play.pressed.emit()
	var g: Node = null
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("ARTE B8 CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.health = 100
	Engine.time_scale = 0.40
	g.player.position = Vector3(-7.0, 0, 19.5)
	g.yaw = -1.35
	g.pitch = -0.05
	g.move_camera()
	var fwd: Vector3 = -g.player.global_transform.basis.z
	var side: Vector3 = g.player.global_transform.basis.x
	for i in range(5):
		g.spawn_wave_actor("walker",
			g.player.position + fwd * (5.5 + float(i / 3) * 2.0) \
			+ side * (float(i % 3) - 1.0) * 1.6, i)
	g.stick = Vector2(0, -1)
	for i in range(30):
		await process_frame
		shot()
		g.health = 100
	g.stick = Vector2.ZERO
	Engine.time_scale = 1.0
	# Pause card, then wardrobe inside the real game.
	g.pause_panel.toggle_pause()
	await hold(16)
	g.pause_panel.open_wardrobe()
	await hold(18)
	var w: Node = g.pause_panel.wardrobe_panel
	var wardrobe_open: bool = w.is_visible_in_tree() and paused
	w.slot_buttons[1].pressed.emit() # head slot, gold tab
	await hold(10)
	w.next_button.pressed.emit() # next head style
	await hold(10)
	w.swatches[3].pressed.emit() # gold swatch, ring shows selection
	await hold(12)
	w.turn_button.pressed.emit() # turntable on the pedestal
	await hold(14)
	w.slot_buttons[0].pressed.emit()
	w.next_button.pressed.emit()
	await hold(12)
	var styled: bool = w.state.manual
	w.back_button.pressed.emit()
	await hold(12)
	var back_ok: bool = paused and not w.visible \
		and g.pause_panel.pause_items.visible
	g.pause_panel.toggle_pause()
	await hold(8)
	var resumed: bool = not paused
	Engine.time_scale = 0.40
	var shots := 0
	for s in range(2):
		g.fire_cd = 0.0
		g.fire()
		shots += 1
		for i in range(12):
			await process_frame
			shot()
			g.health = 100
	Engine.time_scale = 1.0
	var ok: bool = wardrobe_open and styled and back_ok and resumed \
		and shots == 2 and frame_no >= 160 and g.grenades == 2
	print("ARTE B8 CAPTURE wardrobe=", wardrobe_open, " styled=", styled,
		" back=", back_ok, " resumed=", resumed, " shots=", shots,
		" grenades=", g.grenades, " frames=", frame_no)
	print("ARTE B8 CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
