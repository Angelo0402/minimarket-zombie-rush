extends SceneTree

func _initialize()->void:
	call_deferred("run")

func wait_for_ride(lift)->bool:
	for i in 120:
		await process_frame
		if not lift.riding: return true
	return false

func run()->void:
	seed(192)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	var lift=g.tower_lift
	g.player.position=Vector3(14.5,0,84)
	g.spawn_wave_actor("brute",Vector3(0,0,23),g.wave_actors.size())
	var actor:Node3D=g.wave_actors.back()
	var fx=g.fx
	var hp:int=actor.get_meta("hp")
	var blasts:int=fx.blasts
	fx.ignite(actor)
	fx.grenade(actor.global_position+Vector3.UP*1.5,actor.global_position)
	var age:float=fx.age
	var original_mode:int=fx.process_mode
	var accepted:bool=lift.request()
	var up:bool=await wait_for_ride(lift)
	for i in 90: await process_frame
	var frozen:bool=is_instance_valid(actor) and actor.get_meta("hp")==hp and fx.blasts==blasts and is_equal_approx(fx.age,age)
	var return_accepted:bool=lift.request()
	var down:bool=await wait_for_ride(lift)
	var mode_restored:bool=fx.process_mode==original_mode
	for i in 40: await process_frame
	var resumed:bool=fx.blasts==blasts+1 and is_instance_valid(actor) and int(actor.get_meta("hp"))<hp and fx.age>age
	print("LIFT STREET FX up=",accepted and up," frozen=",frozen," down=",return_accepted and down," mode_restored=",mode_restored," resumed_once=",resumed)
	quit(0 if accepted and up and frozen and return_accepted and down and mode_restored and resumed else 1)
