extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	var player=g.player
	var hud=g.night_hud
	if not await clear_round():
		quit(1)
		return
	g.wave=9
	g.process_wave(g.wave_delay+.01)
	if g.wave!=10 or not await clear_round():
		quit(1)
		return
	var at:Vector3=player.position
	g.process_wave(g.wave_delay+.01)
	var intact:bool=g.wave==11 and current_scene==g and g.player==player and g.player.position==at and g.district==1 and not g.changing_map
	var reserved:Array=g.wave_queue.duplicate()
	g.start_wave()
	var repeat_ok:bool=g.wave_queue==reserved and g.wave==11 and reserved.count("street_custodian")==1
	# This inherited Foreman-only regression isolates its own encounter after
	# checking the second boss reservation. The full dual-boss test validates
	# the unmodified production queue and both deaths.
	g.wave_queue.erase("street_custodian")
	var ids:Dictionary={}
	var durable:=false
	var one_kill:=false
	var held:=false
	var contact_ok:=false
	var art_ok:=false
	for f in 12000:
		for a in g.wave_actors.duplicate():
			if a.has_meta("street_boss"):
				if not ids.has(a.get_instance_id()):
					# Isolate melee timing from naturally active fireball, as in
					# the existing skin and service-yard regressions.
					g.BossFire.clear(a)
					a.set_meta(&"boss_fire_cooldown",9999.)
					ids[a.get_instance_id()]=true
					var ok:bool=a.get_meta("hp")==28 and a.scale.y>=1.7
					art_ok=a.get_node_or_null("CharacterSkeleton/Visual_Head")!=null and not a.has_meta("roof_boss")
					var old_pos:Vector3=a.position
					var old_player:Vector3=g.player.position
					var old_health:int=g.health
					var delay:float=g.horde_delay
					g.player.position=Vector3(0,0,16.1)
					a.position=Vector3(0,0,17.3)
					g.health=100
					g.horde_delay=99.
					a.set_meta("swing",0.)
					a.set_meta("attack",-1.)
					a.set_meta("recoil",0.)
					g.process_wave(.01)
					g.process_wave(.70)
					var before:bool=g.health==100
					g.process_wave(.06)
					var strike:bool=g.health==77
					g.process_wave(.10)
					contact_ok=before and strike and g.health==77
					a.position=old_pos
					g.player.position=old_player
					g.health=old_health
					g.horde_delay=delay
					for i in 3: g.hit_wave_enemy(a,a.position+Vector3.UP,1)
					durable=ok and g.wave_actors.has(a) and a.get_meta("hp")==25
				if g.wave_queue.is_empty() and g.wave_actors.size()==1:
					held=g.wave_delay<=0 and g.wave==11
					var prior:int=g.enemies_downed
					g.hit_wave_enemy(a,a.position+Vector3.UP,99)
					g.hit_wave_enemy(a,a.position+Vector3.UP,99)
					one_kill=g.enemies_downed==prior+1
			else:
				g.hit_wave_enemy(a,a.position+Vector3.UP,99)
		if g.wave_delay>0: break
		g.health=100
		g.process_wave(1./60.)
		if f%45==0: await process_frame
	if g.wave_delay>0: g.process_wave(g.wave_delay+.01)
	var next:bool=g.wave==12 and current_scene==g and g.night_hud==hud and not g.wave_actors.is_empty()
	print("STREET BOSS repeat=",repeat_ok," rig=",art_ok," contact=",contact_ok," intact=",intact," distinct=",ids.size()," durable=",durable," held=",held," single_kill=",one_kill," next=",next)
	quit(0 if repeat_ok and art_ok and contact_ok and intact and ids.size()==1 and durable and held and one_kill and next else 1)
