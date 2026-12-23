extends SceneTree
## Real title/Play and physical lift; raw viewport input on street and floor 2.
const Landing = preload("res://levels/open_world_tower_landing.gd")
var game: Node
var lift: Node
var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok: errors.append(label)

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	root.push_input(e, true)

func dash_input(kind: String, down: bool) -> void:
	if kind == "touch":
		var e := InputEventScreenTouch.new()
		e.index = 2
		e.position = game.player_dash.button.get_global_rect().get_center()
		e.pressed = down
		root.push_input(e, true)
	elif kind == "pad":
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.device = 3
		e.pressed = down
		root.push_input(e, true)
	else:
		key(KEY_SHIFT, down)

func frames(n: int) -> void:
	for i in n: await process_frame

func trial(kind: String, pos: Vector3, yaw: float, max_distance: float) -> void:
	game.player.position = pos
	game.yaw = yaw
	game.move_camera()
	var ammo: int = game.pistol_ammo
	var grenades: int = game.grenades
	check(is_zero_approx(game.player_dash.cooldown_left), kind + " ready")
	check(game.player_dash.button.is_visible_in_tree(), kind + " visible")
	dash_input(kind, true)
	check(is_equal_approx(game.player_dash.active_left, game.player_dash.DURATION), kind + " start")
	check(game.look_id < 0 and game.shoot_touch < 0 and game.touch_id < 0 and not game.pending_touch_shot, kind + " exclusively owned")
	dash_input(kind, false)
	for i in 14:
		await process_frame
		check(Landing.valid(game.player.position), kind + " kept inside")
	var distance: float = pos.distance_to(game.player.position)
	var ok_distance := absf(distance - 2.16) < 0.02 if max_distance == 0.0 else distance <= max_distance and distance > 0.01
	check(ok_distance, kind + " distance=" + str(distance))
	check(is_equal_approx(game.yaw, yaw) and game.pistol_ammo == ammo and game.grenades == grenades, kind + " no stray aim/fire")
	check(is_zero_approx(game.player_dash.active_left) and game.player_dash.cooldown_left > 0.0, kind + " finished")
	print("ARCADE DASH ", kind, " travel=", distance, " sector=", lift.upstairs)
	await frames(83)

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	game = current_scene
	for i in 1000:
		if not game.intro_playing: break
		await process_frame
	lift = game.tower_lift
	var hud_id: int = game.night_hud.get_instance_id()
	game.player.position = Vector3(14.5, 0, 84)
	await frames(2)
	key(KEY_E, true); key(KEY_E, false)
	check(lift.selecting and lift.selector.visible and not lift.riding, "E opens five-floor picker")
	if not lift.selecting:
		quit(1)
		return
	lift.choices[1].pressed.emit()
	check(lift.riding and lift.curtain.visible and not lift.selecting, "selected floor 2")
	for kind in ["touch", "shift", "pad"]:
		dash_input(kind, true); dash_input(kind, false)
		check(is_zero_approx(game.player_dash.active_left) and is_zero_approx(game.player_dash.cooldown_left), kind + " blocked during ride")
	await frames(80)
	check(lift.floor==2 and lift.upstairs and not lift.riding, "arrived in arcade")
	# Same unobstructed central aisle for each device. User's combat controls
	# must not depend on input hardware after a floor transition.
	for kind in ["touch", "shift", "pad"]:
		await trial(kind, Vector3(59, 0, 84), 0.0, 0.0)
	await trial("touch", Vector3(59, 0, 74.9), 0.0, 0.46) # north wall
	await trial("touch", Vector3(61.5, 0, 83.1), -PI * 0.5, 0.37) # cabinet
	check(lift.upstairs and game.night_hud.get_instance_id() == hud_id, "same floor/HUD")
	print("ARCADE DASH INPUT errors=", errors)
	quit(0 if errors.is_empty() else 1)
