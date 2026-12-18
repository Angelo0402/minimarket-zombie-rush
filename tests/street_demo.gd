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
	game.stick=Vector2(0,-0.92) if t>0.85 and not game.using_rifle and shots==0 else Vector2.ZERO
	if game.using_rifle and shots<9 and game.fire_cd<=0.0:
		if t>4.30+shots*0.27:
			shots+=1
			game.fire()
	if shots==9 and t>7.3 and game.fire_cd<=0.0:
		shots+=1
		game.fire()
	if t>=8.6:
		print("Recorded street→shop demo. Shots=",shots," pistol=",game.pistol_ammo," rifle=",game.rifle_ammo," active_rifle=",game.using_rifle)
		quit()
