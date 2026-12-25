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
	var hud = g.night_hud
	var failures: Array[String] = []
	if g.has_method("mobile_aim_assist") or "aim_assist_locks" in g:
		failures.append("aim assist still present")
	if not is_instance_valid(hud) or not hud.action_buttons.has("switch") or hud.action_buttons.has("reload"):
		failures.append("switch button missing or reload still present")
	else:
		var switch_btn: Control = hud.action_buttons["switch"]
		var rect: Rect2 = switch_btn.get_global_rect()
		var fire: Vector2 = g.fire_button_center()
		if rect.size.x < 70.0 or rect.size.y < 70.0:
			failures.append("switch too small")
		if rect.has_point(fire):
			failures.append("switch overlaps fire")
		for kind in ["aim", "jump", "crouch"]:
			if rect.intersects(hud.action_buttons[kind].get_global_rect()):
				failures.append("switch overlaps " + kind)
	g.weapon_collected = true
	g.rifle_ammo = g.rifle_capacity()
	g.equip(true)
	g.refresh()
	if g.rifle_capacity() != 60 or g.rifle_ammo != 60 or g.ammo != 60:
		failures.append("rifle is not 60 rounds")
	if g.special_capacity("smg") != 60 or g.special_capacity("sniper") != 60:
		failures.append("special weapons are not 60 rounds")
	var before_yaw: float = g.yaw
	if g.wave_actors.size() > 0:
		var actor: Node3D = g.wave_actors[0]
		var to: Vector3 = actor.position - g.player.position
		g.yaw = atan2(-to.x, -to.z) + 0.35
		before_yaw = g.yaw
		g.shoot_touch = 0
		for i in range(12):
			await process_frame
		g.shoot_touch = -1
		if absf(wrapf(g.yaw - before_yaw, -PI, PI)) > 0.001:
			failures.append("held fire pulled aim")
	g.equip(false)
	g.pistol_ammo = g.PISTOL_CAPACITY
	g.fire_cd = 0.0
	g.fire()
	if g.pistol_ammo != g.PISTOL_CAPACITY:
		failures.append("handgun ammo decreased")
	hud._process(0.016)
	if hud.weapon != "pistol":
		failures.append("hud not on pistol")
	var before_weapon: String = g.special_weapon if not g.special_weapon.is_empty() else "rifle" if g.using_rifle else "pistol"
	hud._action_press("switch")
	var after_weapon: String = g.special_weapon if not g.special_weapon.is_empty() else "rifle" if g.using_rifle else "pistol"
	if after_weapon == before_weapon:
		failures.append("switch did not cycle")
	var q := InputEventKey.new()
	q.pressed = true
	q.physical_keycode = KEY_Q
	g._input(q)
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	g._input(wheel)
	print("GAMEPLAY_SWITCH_AMMO_ASSIST ", "PASS" if failures.is_empty() else "FAIL", " ", failures)
	quit(0 if failures.is_empty() else 1)
