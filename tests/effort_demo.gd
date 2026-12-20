extends SceneTree

var game:Node3D
var t:=0.0
var moved:=false

func _initialize() -> void:
	call_deferred("launch")

func launch() -> void:
	game=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene=game
	game.player.position=Vector3(0,0,15.6)
	game.yaw=0.0
	game.pitch=-0.08
	game.health=41
	game.wave_actors[0].position=Vector3(0.72,0,13.45)
	game.wave_actors[1].position=Vector3(-4.5,0,16.0)
	game.move_camera()
	process_frame.connect(run_frame)

func run_frame() -> void:
	t+=1.0/30.0
	if t>1.68 and game.health<=30 and not moved:
		moved=true
	if moved and t<3.7:
		game.stick=Vector2(0.65,0.73)
	elif moved:
		game.stick=Vector2.ZERO
	if t>=5.4:
		var ok:bool=game.hero_events.has("grunt") and game.hero_events.has("pant") and game.hero_events.size()==2
		print("EFFORT CAPTURE ",ok," events=",game.hero_events," HP=",game.health)
		quit(0 if ok else 1)
