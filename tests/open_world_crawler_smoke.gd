extends "res://tests/open_world_endless_title_smoke.gd"

# Empty the real queue by defeating its actors, holding one eligible normal.
func hold_last()->Node3D:
	var keep:Node3D
	for i in 20000:
		g.health=100 # Isolate grenade/hold assertions from unrelated attacks during fast-forward.
		for actor in g.wave_actors.duplicate():
			if actor.has_meta(g.GroundEmergence.ACTIVE): continue
			if not is_instance_valid(keep) and actor.get_meta("kind")=="walker":
				keep=actor
			elif actor!=keep: g.hit_wave_enemy(actor,actor.position,999)
		if is_instance_valid(keep) and g.wave_queue.is_empty() and g.wave_actors.size()==1:
			return keep
		g.process_wave(1./60.)
		if i%60==0: await process_frame
	return null

func grenade_at(actor:Node3D)->bool:
	g.player.position=Vector3(0,0,90)
	g.yaw=0.
	actor.position=Vector3(0,0,84.3)
	var old:int=g.grenades
	var blasts:int=g.fx.blasts
	g.throw_grenade()
	for i in 65:
		await process_frame
		if g.fx.blasts>blasts: break
	return g.grenades==old-1 and g.fx.blasts==blasts+1

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	g.player.position=Vector3(0,0,90)
	var first:=await hold_last()
	if not first or not await grenade_at(first) or g.wave_actors.has(first):
		print("FAIL early grenade"); quit(1); return
	g.process_wave(.02)
	g.wave=5 # seed the previous counter; complete the ordinary wave transition
	g.process_wave(g.wave_delay+.01)
	var c:=await hold_last()
	if g.wave!=6 or not c:
		print("FAIL missing R6 target"); quit(1); return
	for i in 60: await process_frame # settle delayed coins from other kills
	var kills:int=g.enemies_downed
	var cash:int=g.money
	var coins:int=g.drops.size()
	if not await grenade_at(c) or not g.wave_actors.has(c) or int(c.get_meta("hp"))!=2:
		print("FAIL same-actor conversion"); quit(1); return
	var p:=c.position
	var low:bool=g.nearest_contact(p+Vector3(-1,.35,0),p+Vector3(1,.35,0)).get("actor")==c
	var high:bool=g.nearest_contact(p+Vector3(-1,1.45,0),p+Vector3(1,1.45,0)).get("actor")==c
	var ok:bool=low and not high and g.enemies_downed==kills and g.money==cash and g.drops.size()==coins
	for path in ["CharacterSkeleton/Visual_Leg_L","CharacterSkeleton/Visual_Leg_R"]:
		var limb:=c.get_node_or_null(path) as Node3D
		ok=ok and limb!=null and not limb.is_visible_in_tree()
	print("CRAWLER pre movement=",ok," conversion coins before/after=",coins,"/",g.drops.size())
	for i in 120: g.process_wave(1./60.)
	ok=ok and c.position.distance_to(p)>.05 and g.wave==6 and g.wave_delay<0 and g.wave_actors.has(c)
	print("CRAWLER moved=",c.position.distance_to(p)," held=",ok)
	g.hit_wave_enemy(c,c.position,2)
	var payout:int=g.drops.size()
	g.hit_wave_enemy(c,c.position,2)
	for i in 60: await process_frame
	ok=ok and g.enemies_downed==kills+1 and payout+1==g.drops.size() and int(g.drops.back().get_meta("value"))==10 and g.wave_actors.is_empty()
	g.process_wave(.02)
	g.process_wave(g.wave_delay+.01)
	ok=ok and g.wave==7 and g==current_scene
	print("CRAWLER R1 lethal, R6 same actor 2HP, low/high=",low,"/",high," payout/hold/advance R",g.wave," PASS=",ok)
	quit(0 if ok else 1)
