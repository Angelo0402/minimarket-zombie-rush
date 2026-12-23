extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1200:
		if not g.intro_playing: break
		await process_frame
	if g.intro_playing or not g.is_open_world_run() or not await clear_round():
		quit(1)
		return
	# Allow the preceding real round's delayed rewards to finish.
	for i in 40: await process_frame
	for old in g.ammo_drops: old.queue_free()
	g.ammo_drops.clear()
	g.wave=4
	g.process_wave(g.wave_delay+.01)
	var budget:int=g.wave_actors.size()+g.wave_queue.size()
	g.health=100
	var seen:=0
	var duplicate_ok:=false
	var near_ok:=false
	var far_ok:=true
	var wall_ok:=false
	var ash_ok:=true
	var spent_cap:=false
	for frame in 6000:
		for a in g.wave_actors.duplicate():
			if a.get_node_or_null("FirehoundVisual")==null:
				errors.append("unexpected actor")
				break
			var last:bool=g.wave_queue.is_empty() and g.wave_actors.size()==1
			if last:
				for i in 3:
					g.spawn_ammo_drop(g.player.position+Vector3(10+i,0,4))
				spent_cap=g.ammo_drops.size()==3
			a.position=g.player.position+Vector3(0.8 if seen==0 else 6.,0,0)
			var saved_pos:Vector3=g.player.position
			if seen==1:
				# Real paid service door is still locked. Close but occluded.
				g.player.position=Vector3(-7.30,0,90.25)
				a.position=Vector3(-8.96,0,90.25)
			var hp:int=g.health
			var down:int=g.enemies_downed
			var wallet_before:int=g.money
			g.hit_wave_enemy(a,a.position,9999)
			ash_ok=ash_ok and a.get_node("FirehoundVisual").has_meta("defeat_visual") and not a.get_node("FirehoundVisual/Chest/Embers").visible
			if g.enemies_downed!=down+1 or g.money!=wallet_before+10:
				errors.append("real dog did not die")
				break
			if seen==0:
				near_ok=g.health==hp-2
				var balance:int=g.money
				g.hit_wave_enemy(a,a.position,9999)
				duplicate_ok=g.health==hp-2 and g.enemies_downed==down+1 and g.money==balance
			elif seen==1:
				wall_ok=g.health==hp
				g.player.position=saved_pos
			else: far_ok=far_ok and g.health==hp
			seen+=1
		if not errors.is_empty() or g.wave_delay>0: break
		g.process_wave(1./60.)
	var gold:Array=[]
	for crate in g.ammo_drops:
		if crate.get_meta(&"firehound_max_ammo",false): gold.append(crate)
	var bounded:bool=g.ammo_drops.size()<=3
	var refill:=false
	if gold.size()==1:
		g.player.position=gold[0].position
		g.pistol_ammo=1
		g.ammo=1
		g.update_ammo_drops(.016)
		refill=g.pistol_ammo==g.PISTOL_CAPACITY and not g.ammo_drops.has(gold[0])
	# Clear ordinary test-fill crates after verified collection so any delayed
	# native dog ammo callback would become observable rather than hit the cap.
	for old in g.ammo_drops: old.queue_free()
	g.ammo_drops.clear()
	for i in 45: await process_frame
	var delayed:bool=g.ammo_drops.is_empty() and g.world_ammo_round!=5 # no ordinary quota reserved in a guaranteed dog round
	var passed:bool=delayed and wall_ok and ash_ok and errors.is_empty() and budget==8 and seen==8 and near_ok and far_ok and duplicate_ok and spent_cap and bounded and gold.size()==1 and refill
	print("FIREHOUND REWARDS wall=",wall_ok," ash=",ash_ok," delayed=",delayed," budget=",budget," kills=",seen," near=",near_ok," far=",far_ok," duplicate=",duplicate_ok," cap=",spent_cap," bounded=",bounded," gold=",gold.size()," collected=",refill," errors=",errors)
	quit(0 if passed else 1)
