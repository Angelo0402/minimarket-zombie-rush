extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.wave_mode=false
	root.add_child(game)
	await process_frame
	var ok := true
	var down := InputEventScreenTouch.new()
	down.index=7
	down.position=Vector2(122,550)
	down.pressed=true
	game._input(down)
	var drag := InputEventScreenDrag.new()
	drag.index=7
	drag.position=down.position+Vector2(60,0)
	game._input(drag)
	var prior: Vector3=game.player.position
	game._process(0.04)
	ok=ok and game.player.position.x>prior.x
	down.pressed=false
	game._input(down)
	ok=ok and game.stick==Vector2.ZERO
	var aim_touch:=InputEventScreenTouch.new()
	aim_touch.index=8
	aim_touch.position=Vector2(1010,320)
	aim_touch.pressed=true
	game._input(aim_touch)
	var look:=InputEventScreenDrag.new()
	look.index=8
	look.relative=Vector2(50,0)
	game._input(look)
	ok=ok and is_equal_approx(game.yaw,-0.2)
	game.move_camera()
	var center: Vector2=game.get_viewport().get_visible_rect().size*0.5
	game.enemy.position=game.camera.project_position(center,5.0)-Vector3.UP
	for i in range(3):
		game.fire_cd=0
		game.fire()
		game.advance_shots(0.35)
	await create_timer(0.50).timeout
	ok=ok and not is_instance_valid(game.enemy) and is_instance_valid(game.coin) and game.ammo==9
	if is_instance_valid(game.coin):
		game.coin.position=game.player.position
		game._process(0.01)
	ok=ok and game.money==10 and game.wave==2 and game.ammo==9
	print("PASS: touch movement, aim, fire, kill, loot and next wave" if ok else "FAIL: gameplay smoke test")
	quit(0 if ok else 1)
