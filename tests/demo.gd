extends SceneTree
var game
var t:=0.0
var shots:=0
func _initialize() -> void:
	call_deferred("launch")
func launch() -> void:
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.wave_mode=false
	root.add_child(game)
	process_frame.connect(run_frame)
func run_frame() -> void:
	t+=0.05
	if t<1.25:
		game.stick=Vector2(-0.29,-0.74)
	elif t<2.0:
		game.stick=Vector2(0.07,-0.48)
	else:
		game.stick=Vector2.ZERO
	if t>1.5 and is_instance_valid(game.enemy):
		var m: Vector2=game.get_viewport().get_visible_rect().size*0.5
		var q: Vector2=game.camera.unproject_position(game.enemy.position+Vector3.UP)-m
		game.yaw-=q.x*0.00027
		game.pitch=clampf(game.pitch-q.y*0.00022,-0.27,0.26)
	if t>2.4+shots*0.40 and shots<3:
		shots+=1
		game.fire()
	if t>3.0 and is_instance_valid(game.coin):
		var d:Vector3=game.coin.position-game.player.position
		var m:=Basis(Vector3.UP,-game.yaw)*d
		game.stick=Vector2(m.x,m.z).limit_length()
	if t>=6.0:
		print("Captured game state: wave=",game.wave," ammo=",game.ammo," coins=",game.money)
		quit()
