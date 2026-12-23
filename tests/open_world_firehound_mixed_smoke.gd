extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	if not await clear_round():
		quit(1)
		return
	g.wave=14
	g.process_wave(g.wave_delay+.01)
	if g.wave!=15 or not await clear_round():
		quit(1)
		return
	var alarms:int=g.firehound_weather.alarm_count
	var old_gold:Dictionary={}
	for crate in g.ammo_drops:
		if crate.get_meta("firehound_max_ammo",false): old_gold[crate.get_instance_id()]=true
	g.process_wave(g.wave_delay+.01)
	var dogs:Dictionary={}
	var people:Dictionary={}
	var low:=false
	var high:=false
	var human:=false
	var near_ok:=true
	var overlap:=false
	var all_dogs_paid_once:=true
	var ordinary_before:Dictionary={}
	for crate in g.ammo_drops:ordinary_before[crate.get_instance_id()]=true
	var witness:Node3D
	var weather_quiet:=true
	var ok:bool=g.wave==16 and old_gold.size()==1
	var start:Vector3=g.player.position
	for f in 18000:
		weather_quiet=weather_quiet and not g.firehound_weather.active and g.firehound_weather.alarm_count==alarms
		for actor in g.wave_actors.duplicate():
			if actor.has_meta(g.GroundEmergence.ACTIVE): continue
			if not actor.has_meta("firehound") and dogs.is_empty() and (not is_instance_valid(witness) or actor==witness):
				witness=actor
				continue
			# Stage close targets on clear pavement; use native trace/damage.
			actor.position=start+Vector3(1.2,0,0)
			var p:Vector3=actor.position
			if actor.has_meta("firehound"):
				dogs[actor.get_instance_id()]=true
				low=low or g.nearest_contact(p+Vector3(-.7,.45,0),p+Vector3(.7,.45,0)).get("actor")==actor
				high=high or g.nearest_contact(p+Vector3(-.7,1.45,0),p+Vector3(.7,1.45,0)).get("actor")==actor
				if is_instance_valid(witness) and g.wave_actors.has(witness):
					witness.position=p+Vector3(1.6,0,0)
					var left:=p+Vector3(-1.3,0,0)
					var right:=p+Vector3(2.5,0,0)
					overlap=g.nearest_contact(left+Vector3.UP*.45,right+Vector3.UP*.45).get("actor")==actor and g.nearest_contact(left+Vector3.UP*1.45,right+Vector3.UP*1.45).get("actor")==witness
				# Mixed dogs receive normal direct cash; the R15 guaranteed crate does not repeat.
				var cash:int=g.money
				var kills:int=g.enemies_downed
				var hp:int=g.health
				g.hit_wave_enemy(actor,p,999)
				g.hit_wave_enemy(actor,p,999)
				all_dogs_paid_once=all_dogs_paid_once and g.money==cash+10 and g.enemies_downed==kills+1
				near_ok=near_ok and g.health==hp-2
			else:
				people[actor.get_instance_id()]=true
				human=human or g.nearest_contact(p+Vector3(-.7,1.25,0),p+Vector3(.7,1.25,0)).get("actor")==actor
				g.hit_wave_enemy(actor,p,999)
		if g.wave_delay>0: break
		g.process_wave(1./60.)
		if f%45==0: await process_frame
	for f in 60: await process_frame
	var ordinary_count:=0
	for crate in g.ammo_drops:
		if not ordinary_before.has(crate.get_instance_id()) and not crate.get_meta("firehound_max_ammo",false): ordinary_count+=1
		if crate.get_meta("firehound_max_ammo",false) and not old_gold.has(crate.get_instance_id()): ok=false
	ok=ok and g.wave_delay>0 and g.wave_queue.is_empty() and g.wave_actors.is_empty()
	if g.wave_delay>0: g.process_wave(g.wave_delay+.01)
	ok=ok and g.wave==17 and dogs.size()==2 and people.size()>0 and low and not high and human and near_ok and overlap and all_dogs_paid_once and ordinary_count<=1 and weather_quiet and g.firehound_weather.alarm_count==alarms and g.district==1 and current_scene==g and not g.changing_map
	print("MIXED R16 dogs=",dogs.size()," humanoids=",people.size()," low/high/human=",low,"/",high,"/",human," blast_once=",near_ok," overlap/ordinary_count/weather=",overlap,"/",ordinary_count,"/",weather_quiet," next=",g.wave," PASS=",ok)
	quit(0 if ok else 1)
