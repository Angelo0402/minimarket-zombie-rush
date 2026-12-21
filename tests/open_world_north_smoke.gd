extends SceneTree
func _initialize()->void:
	call_deferred("run")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	var wave:int = g.wave
	# Stage beside the existing north gap; every subsequent movement uses live collision.
	g.player.position=Vector3(0,0,61.5)
	for i in 650:
		g.player.position=g.constrain_move(g.player.position,g.player.position+Vector3(0,0,.1))
	var furthest:float=g.player.position.z
	for i in 650:
		g.player.position=g.constrain_move(g.player.position,g.player.position-Vector3(0,0,.1))
		if g.player.position.z<61.7: break
	var back:bool=g.player.position.z<61.7
	var wall:=Vector3(8,0,61.5)
	for i in 75:
		wall=g.constrain_move(wall,wall+Vector3(0,0,.1))
	# Deliberately stage a production enemy near the seam; use real pursuit ticks.
	g.player.position=Vector3(0,0,69.0)
	g.spawn_wave_actor("runner",Vector3(0,0,60.8),0)
	var pursuer:Node3D=g.wave_actors.back()
	for i in 240:
		g.process_wave(1.0/60.0)
		if pursuer.position.z>65.0: break
	var crossed_enemy:=pursuer.position.z>65.0
	var ok:bool=crossed_enemy and g.is_open_world_run() and furthest>109 and furthest<113 and back and wall.z<64 and current_scene==g and wave==g.wave and not is_instance_valid(g.gate)
	print("NORTH production collision: far=",furthest," back=",back," blocked_at=",wall.z," same_wave=",wave==g.wave," enemy_z=",pursuer.position.z," pass=",ok)
	quit(0 if ok else 1)
