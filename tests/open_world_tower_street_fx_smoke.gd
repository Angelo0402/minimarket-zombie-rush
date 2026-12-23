extends SceneTree

func _initialize()->void:
	call_deferred("run")

func wait_for_ride(lift)->bool:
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
	var lift=g.tower_lift
	g.player.position=Vector3(14.5,0,84)
	g.spawn_wave_actor("brute",Vector3(0,0,23),g.wave_actors.size())
	var actor:Node3D=g.wave_actors.back()
	var id:=actor.get_instance_id()
	var fx=g.fx
	# Keep the director still; fire, lift and grenade are independent live clocks.
	g.set_process(false)
	var original_mode:int=fx.process_mode
	actor.set_meta("hp",20)
	var initial:int=actor.get_meta("hp")
	var blasts:int=fx.blasts
	fx.grenade(actor.position+Vector3.UP,actor.position)
	for i in 45:await process_frame
	var wounded:int=actor.get_meta("hp")
	var positive:bool=fx.blasts==blasts+1 and wounded<initial and wounded>0
	fx.grenade(actor.global_position+Vector3.UP,actor.global_position)
	var marker:Node3D=fx.get_child(-1)
	var origin:=actor.position
	var up:bool=lift.request_floor(2) and await wait_for_ride(lift)
	var transferred:bool=up and g.tower_floor_id()==2 and actor.get_instance_id()==id and g.wave_actors.has(actor) and g.tower_actor_active(actor) and actor.position.distance_to(origin)>10 and int(actor.get_meta("hp"))==wounded
	var tagged_up:bool=bool(actor.get_meta(&"tower_arcade_actor",false)) and int(actor.get_meta(&"tower_floor_id",-1))==2
	for i in 90:
		g.process_wave(1.0/60.0)
		await process_frame
	var isolated:bool=actor.get_meta("hp")==wounded and fx.blasts==blasts+1
	fx.ignite(actor)
	var bound:=false
	for i in 180:
		g.process_wave(1.0/60.0)
		await process_frame
		if int(actor.get_meta("hp"))<wounded:
			bound=fx.burned.has(actor)
			break
	var hp_up:int=actor.get_meta("hp")
	var direct_return:bool=lift.request_floor(1) and await wait_for_ride(lift)
	var restored:bool=direct_return and g.tower_floor_id()==1 and actor.get_instance_id()==id and g.wave_actors.has(actor) and g.tower_actor_active(actor) and int(actor.get_meta("hp"))==hp_up
	for i in 180:
		g.process_wave(1.0/60.0)
		await process_frame
		if int(actor.get_meta("hp"))<hp_up:break
	var restored_mode:bool=fx.process_mode==original_mode and not bool(actor.get_meta(&"tower_arcade_actor",false)) and int(actor.get_meta(&"tower_floor_id",-1))==1
	var resumed:bool=int(actor.get_meta("hp"))<hp_up
	var canceled:bool=not is_instance_valid(marker) and fx.blasts==blasts+1
	print("LIFT STREET FX positive=",positive," transferred=",transferred," burn_followed=",bound," returned=",restored," resumed=",resumed," old_fuse_cancelled=",canceled," isolated_90=",isolated," meta_up=",tagged_up," mode_down=",restored_mode)
	quit(0 if positive and transferred and bound and restored and resumed and canceled and isolated and tagged_up and restored_mode else 1)
