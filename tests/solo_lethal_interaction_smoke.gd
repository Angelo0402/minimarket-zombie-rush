extends SceneTree
# Window before the next process tick handles death, not the post-restart scene.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(240).timeout.connect(func(): quit(2))
	var ok := true
	for mode in ["box_key","box_touch","claim_key","claim_touch","wall","board"]:
		for lethal in [true,false]:
			var passed: bool = await probe(mode, lethal)
			ok = passed and ok
	quit(0 if ok else 1)

func probe(mode: String, lethal: bool) -> bool:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game = current_scene
	while game.intro_playing: await process_frame
	var box = game.mystery_box
	var window = game.d1_boarded_entry
	match mode:
		"board":
			if not window.tear_board(): return false
			game.player.position = Vector3(-3.9,0,8)
		"wall":
			game.player.position = game.wall_weapon.global_position + Vector3.BACK * 0.6
		_:
			game.player.position = box.HERE + Vector3.BACK * 1.45
	for i in 3: await process_frame
	game.money = 90
	if mode.begins_with("claim"):
		game.health = 10000 # Survive the live street wave while the paid spin resolves.
		for down in [true,false]:
			var purchase := InputEventKey.new()
			purchase.physical_keycode = KEY_E
			purchase.keycode = KEY_E
			purchase.pressed = down
			root.push_input(purchase,true)
		for i in 300:
			if box.state == &"reveal" and box.button.visible: break
			await physics_frame
		if not box.button.visible or box.state != &"reveal" or box.roll_count != 1 or box.claim_count != 0 or game.money != 60: return false
	if lethal: game.hurt_player(20000)
	if (game.health == 0) != lethal or game.resetting_run: return false
	if mode.ends_with("touch"):
		for down in [true,false]:
			var touch := InputEventScreenTouch.new()
			touch.index = 3
			touch.position = box.button.get_global_rect().get_center()
			touch.pressed = down
			root.push_input(touch,true)
	else:
		for down in [true,false]:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_E
			key.keycode = KEY_E
			key.pressed = down
			root.push_input(key,true)
	var accepted: bool
	match mode:
		"board": accepted = window.busy
		"wall": accepted = game.wall_weapon.owned()
		"claim_key","claim_touch": accepted = box.claim_count == 1
		_: accepted = box.roll_count == 1
	var expected_cash := 90 if lethal or mode == "board" else 60
	if mode.begins_with("claim"):
		expected_cash = 60 # No second charge, no refund.
		if box.roll_count != 1 or (lethal and box.state != &"reveal"): return false
	var passed: bool = accepted == (not lethal) and game.money == expected_cash
	print("LETHAL_INTERACT ",mode," lethal=",lethal," accepted=",accepted," cash=",game.money," pass=",passed)
	return passed
