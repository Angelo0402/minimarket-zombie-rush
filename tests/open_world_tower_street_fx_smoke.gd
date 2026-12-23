extends SceneTree
func _initialize()->void:call_deferred("run")
func ride(lift)->bool:
	if not lift.request():return false
	for i in 120:
		await process_frame
		if not lift.riding:return true
	return false
func run()->void:
	seed(192)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing:break
		await process_frame
	g.horde_delay=999.
	var lift=g.tower_lift
	g.player.position=Vector3(14.5,0,84)
	g.spawn_wave_actor("brute",Vector3(0,0,23),g.wave_actors.size())
	var actor:Node3D=g.wave_actors.back()
	actor.set_meta("hp",20)
	for a in g.wave_actors:a.set_meta("speed",0.)
	var fx=g.fx
	var hp:int=actor.get_meta("hp")
	var blasts:int=fx.blasts
	var original_mode:int=fx.process_mode
	# This grenade starts on the street. It must not damage the transferred
	# actor or be replayed after the lift goes back.
	fx.grenade(actor.global_position+Vector3.UP*1.5,actor.global_position)
	var up:bool=await ride(lift)
	for a in g.wave_actors:a.set_meta("swing",999.)
	for i in 90:await process_frame
	var isolated:bool=is_instance_valid(actor) and actor.get_meta("hp")==hp and fx.blasts==blasts+1 and actor.get_meta(&"tower_arcade_actor",false)
	fx.ignite(actor)
	for i in 45:await process_frame
	var burned:bool=is_instance_valid(actor) and int(actor.get_meta("hp"))<hp
	var down:bool=await ride(lift)
	for i in 40:await process_frame
	var preserved:bool=fx.blasts==blasts+1 and is_instance_valid(actor) and not actor.get_meta(&"tower_arcade_actor",false) and fx.process_mode==original_mode
	print("LIFT FX up=",up," cross_floor_grenade_isolated=",isolated," local_burn=",burned," down=",down," no_replay=",preserved)
	quit(0 if up and isolated and burned and down and preserved else 1)
