extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.wave_mode=false
	root.add_child(game)
	await process_frame
	var ok:bool=game.player.position.z>game.DOOR_Z and not game.using_rifle and game.ammo==12
	var blocked:Vector3=game.constrain_move(Vector3(3,0,10),Vector3(3,0,8))
	ok=ok and blocked.z>game.DOOR_Z
	game.fire_cd=0
	game.fire()
	ok=ok and game.pistol_ammo==11
	var down:=InputEventScreenTouch.new()
	down.index=7
	down.position=Vector2(122,550)
	down.pressed=true
	game._input(down)
	var drag:=InputEventScreenDrag.new()
	drag.index=7
	drag.position=down.position+Vector2(0,-78)
	game._input(drag)
	for i in range(180):
		game._process(1.0/60.0)
	down.pressed=false
	game._input(down)
	ok=ok and game.player.position.z<game.DOOR_Z and game.using_rifle and game.ammo==9
	for i in range(9):
		game.fire_cd=0
		game.fire()
	ok=ok and game.rifle_ammo==0 and not game.using_rifle and game.ammo==11
	game.fire_cd=0
	game.fire()
	ok=ok and game.pistol_ammo==10
	game.free()
	await process_frame
	print("PASS: spawn in street with handgun, wall blocks movement, touch enters shop, rifle pickup, 9 rifle shots, preserved pistol magazine and fallback fires" if ok else "FAIL: street/weapon loop")
	quit(0 if ok else 1)
