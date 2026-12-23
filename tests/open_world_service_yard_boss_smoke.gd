extends "res://tests/open_world_endless_title_smoke.gd"
const Visibility:=preload("res://levels/d1_spawn_visibility.gd")
const YardChase:=preload("res://levels/open_world_service_yard_route.gd")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	root.size=Vector2i(1560,720)
	var hud=g.night_hud
	var player=g.player
	if not await clear_round():
		quit(1)
		return
	g.wave=9 # Counter only; play actual dog wave and its intermission.
	g.process_wave(g.wave_delay+.01)
	if g.wave!=10 or not await clear_round():
		quit(1)
		return
	player.position=Vector3(29,0,135)
	var cam:Camera3D=g.camera
	cam.look_at_from_position(Vector3(29,80,135),player.position,Vector3.FORWARD)
	g.process_wave(g.wave_delay+.01)
	var reserved:int=g.wave_queue.size()
	for i in 60: g.process_wave(1./60.)
	var held:bool=g.wave==11 and reserved>0 and g.wave_actors.is_empty() and g.wave_queue.size()==reserved
	cam.look_at_from_position(Vector3(29,2.5,135),Vector3(40,1,135),Vector3.UP)
	var boss:Node3D
	for i in 120:
		g.process_wave(1./60.)
		for a in g.wave_actors:
			if a.has_meta("street_boss"): boss=a
		if boss: break
	if not boss:
		print("SERVICE YARD BOSS missing (overhead hold=",held,")")
		quit(1)
		return
	var site:Vector3=boss.get_meta("street_boss_spawn")
	var gap:=site.distance_to(player.position)
	var hidden:=site.x>=16. and site.z>=129 and site.z<=144 and gap>=10 and gap<=24 and Visibility.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.,site,g.d1_opaque_spawn_cover,1.55,3.90)
	var id:=boss.get_instance_id()
	# Isolate the pre-existing pursuit and 23-point melee contract.
	# Clear any naturally started cast before staging isolated pursuit/melee.
	g.BossFire.clear(boss)
	boss.set_meta(&"boss_fire_cooldown",9999.)
	var sweep:=true
	var directions:Array[bool]=[]
	var max_step:=0.
	# Only the target is staged. The same naturally spawned boss walks every step.
	g.horde_delay=999.
	for target:Vector3 in [Vector3(4,0,132),Vector3(29,0,136)]:
		player.position=target
		var portals:Dictionary={}
		var struck:=false
		g.health=100
		for i in 4200:
			var prev:=boss.position
			g.process_wave(1./60.)
			var now:=boss.position
			max_step=maxf(max_step,now.distance_to(prev))
			sweep=sweep and YardChase.clear_sweep(g.map_boxes,prev,now)
			for x:float in [8.5,15.9]:
				if (prev.x<x)!=(now.x<x): portals[x]=true
			if g.health<100:
				struck=g.health==77
				break
		directions.append(portals.size()==2 and struck)
		print("YARD BOSS pursuit target=",target," ended=",boss.position," crossed=",portals," contact=",struck)
	# Resolve the remaining wave through the director, holding the real boss to last.
	g.horde_delay=0.
	var duplicate:=false
	for i in 12000:
		for a in g.wave_actors.duplicate():
			if a==boss: continue
			duplicate=duplicate or (a.has_meta("street_boss") and not a.get_meta("custodian_boss",false))
			g.hit_wave_enemy(a,a.position+Vector3.UP,99)
		if g.wave_queue.is_empty() and g.wave_actors.size()==1: break
		g.health=100
		g.process_wave(1./60.)
		if i%45==0: await process_frame
	var last:bool=g.wave==11 and g.wave_actors.size()==1 and g.wave_actors.has(boss) and boss.get_instance_id()==id and g.wave_queue.is_empty() and not duplicate
	for i in 65: await process_frame
	var tokens:Dictionary={}
	for drop in g.drops: tokens[drop.get_instance_id()]=true
	var wallet:int=g.money
	var kills:int=g.enemies_downed
	g.hit_wave_enemy(boss,boss.position+Vector3.UP,99)
	g.hit_wave_enemy(boss,boss.position+Vector3.UP,99)
	for i in 65: await process_frame
	var rewards:=0
	for drop in g.drops:
		if not tokens.has(drop.get_instance_id()) and drop.get_meta("value",0)==25: rewards+=1
	var paid:bool=rewards==0 and g.money==wallet+25 and g.enemies_downed==kills+1 and g.wave_delay>0
	g.process_wave(g.wave_delay+.01)
	var next:bool=g.wave==12 and g==current_scene and player==g.player and hud==g.night_hud
	var ok:=held and hidden and directions==[true,true] and sweep and max_step<.2 and last and paid and next
	print("SERVICE YARD BOSS site=",site," deferred=",held," hidden=",hidden," chase=",directions," hull=",sweep," max_step=",max_step," last=",last," reward=",rewards," next=",next," pass=",ok)
	quit(0 if ok else 1)
