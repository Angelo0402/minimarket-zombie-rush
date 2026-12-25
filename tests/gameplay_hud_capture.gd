extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.set_process(false)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	g.weapon_collected = true
	g.rifle_ammo = 60
	g.equip(true)
	g.refresh()
	g.night_hud._process(0.016)
	await _shot("/opt/cursor/artifacts/hud_switch_rifle60.png")
	g.equip(false)
	g.pistol_ammo = g.PISTOL_CAPACITY
	g.refresh()
	g.night_hud._process(0.016)
	await _shot("/opt/cursor/artifacts/hud_handgun_inf.png")
	print("GAMEPLAY_HUD_CAPTURE done")
	quit(0)

func _shot(path: String) -> void:
	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)
		print("saved ", path)
