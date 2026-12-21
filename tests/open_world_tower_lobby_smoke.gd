extends SceneTree

func _initialize()->void:
	call_deferred("run")

func stride(g, direction:Vector3, frames:int)->void:
	for i in frames:
		g.player.position=g.constrain_move(g.player.position,g.player.position+direction*.08)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	var hud=g.night_hud
	var n:int=g.wave
	g.player.position=Vector3(3,0,84)
	stride(g,Vector3.RIGHT,115)
	var inside:bool=g.player.position.x>11.5
	stride(g,Vector3.RIGHT,90)
	var rear:bool=g.player.position.x<15.7
	stride(g,Vector3.LEFT,155)
	var outside:bool=g.player.position.x<7.0
	g.player.position=Vector3(6.5,0,80)
	stride(g,Vector3.RIGHT,85)
	var wall:bool=g.player.position.x<8.6
	g.player.position=Vector3(12,0,84)
	g.spawn_wave_actor("runner",Vector3(6.8,0,80),0)
	var runner:Node3D=g.wave_actors.back()
	for i in 400:
		g.process_wave(1.0/60.0)
		if runner.position.x>9.0: break
	var pursuit:=runner.position.x>9.0
	g.player.position=Vector3(5,0,79.5)
	for i in 400:
		g.process_wave(1.0/60.0)
		if runner.position.x<7.6: break
	var follows_out:=runner.position.x<7.6
	var ok:bool=pursuit and follows_out and inside and outside and rear and wall and g==current_scene and n==g.wave and hud==g.night_hud and is_instance_valid(hud) and not g.changing_map
	print("TOWER lobby entry=",inside," exit=",outside," backstop=",rear," facade=",wall," pursuit_in=",pursuit," pursuit_out=",follows_out," preserved=",ok)
	quit(0 if ok else 1)
