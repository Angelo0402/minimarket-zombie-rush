extends "res://tests/open_world_north_extension_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	var player=g.player
	var hud=g.night_hud
	var wave:int=g.wave
	var skin:=skin_state(player)
	# Stage at the north street. Both crossings use the viewport joystick.
	player.position=Vector3(5,0,135)
	g.yaw=0
	var across:=walk(Vector2(31,135),1100)
	var back:=walk(Vector2(5,135),1100)
	var same:bool=g==current_scene and player==g.player and hud==g.night_hud and wave==g.wave and not skin.is_empty() and skin==skin_state(player)
	var cover:bool=int(g.nearest_contact(Vector3(25,1,135),Vector3(25,1,130),true).kind)!=0
	var limit:Vector3=g.constrain_move(Vector3(31,0,135),Vector3(40,0,135))
	var crate:Vector3=g.constrain_move(Vector3(25,0,135),Vector3(25,0,130))
	var passage:bool=int(g.nearest_contact(Vector3(12,1,135),Vector3(31,1,135),true).kind)==0
	for actor in g.wave_actors: actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	player.position=Vector3(27,0,137)
	g.spawn_wave_actor("runner",Vector3(5,0,130),0)
	var runner:Node3D=g.wave_actors.back()
	var max_step:=0.0
	var hp:int=g.health
	for i in 1500:
		var before:=runner.position
		g.process_wave(1.0/60)
		max_step=maxf(max_step,before.distance_to(runner.position))
		if g.health<hp: break
	var inside:=runner.position
	var contacted:bool=g.health<hp
	player.position=Vector3(4,0,130)
	for i in 1500:
		var before:=runner.position
		g.process_wave(1.0/60)
		max_step=maxf(max_step,before.distance_to(runner.position))
		if runner.position.x<7: break
	var ok:bool=across and back and same and cover and passage and limit.x<34 and crate.z>131.85 and inside.x>24 and runner.position.x<7 and contacted and max_step<.2
	print("SERVICE YARD joystick=",across,"/",back," continuity=",same," cover=",cover," clear=",passage," stops=",limit,"/",crate," runner=",inside,"/",runner.position," contact=",contacted," max_step=",max_step," pass=",ok)
	quit(0 if ok else 1)
