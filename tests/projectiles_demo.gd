extends SceneTree
var g
var t:=0.0
var shots:=0
func _initialize() -> void:
	call_deferred("launch")
func launch() -> void:
	g=(load("res://main.tscn") as PackedScene).instantiate()
	g.wave_mode=false
	root.add_child(g)
	g.pitch=-0.096
	g.move_camera()
	# Set the starting positions only. The game handles all movement and hits.
	g.enemy.position=Vector3(0.91,0,10.8)
	process_frame.connect(run_frame)
func run_frame() -> void:
	t+=1.0/30.0
	if shots<3 and t>=0.9+shots*0.63:
		# Follow the moving target with the same camera controls used by the player.
		var d:Vector3=g.enemy.position-g.player.position
		g.yaw=atan2(-d.x,-d.z)+atan2(0.92,d.length())
		var length:=d.length()+2.92
		g.pitch=clampf((1.07+(1.03-2.48)*10.0/length)/11.0,-0.27,0.26)
		g.move_camera()
		g.fire()
		shots+=1
	if t>=4.35:
		var ok:bool=g.hits==3 and is_instance_valid(g.last_fallen) and g.last_fallen.rotation.x < -1.4 and is_instance_valid(g.coin)
		print("CAPTURE ",ok," shots=",shots," hits=",g.hits," coin=",is_instance_valid(g.coin))
		quit(0 if ok else 1)
