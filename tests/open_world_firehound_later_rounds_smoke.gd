extends "res://tests/open_world_endless_title_smoke.gd"
## Seed only the prior round counter; exercise the real clear→start path.
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	var hud=g.night_hud
	var expected:Dictionary={10:12,15:16}
	var hp_by_round:Dictionary={10:5,15:6}
	var ok:=true
	for target in [10,15]:
		if not await clear_round():
			ok=false
			break
		# Let previous round callbacks finish before jumping the counter.
		for frame in 40: await process_frame
		var old_gold:Array=[]
		for crate in g.ammo_drops:
			if crate.get_meta("firehound_max_ammo",false): old_gold.append(crate.get_instance_id())
		var older_alarm:int=g.firehound_weather.alarm_count
		g.wave=target-1
		g.process_wave(g.wave_delay+.01)
		var n:int=g.wave_actors.size()+g.wave_queue.size()
		var only:bool=n==expected[target] and g.wave==target
		for kind in g.wave_queue: only=only and kind=="firehound"
		var seen:Dictionary={}
		for f in 12000:
			for actor in g.wave_actors.duplicate():
				only=only and actor.has_meta("firehound") and actor.get_node_or_null("FirehoundVisual")!=null and actor.get_meta("hp")==hp_by_round[target]
				seen[actor.get_instance_id()]=true
				g.hit_wave_enemy(actor,actor.position,999)
			if g.wave_delay>0: break
			g.process_wave(1./60.)
			if f%60==0: await process_frame
		var cleared:bool=g.wave_actors.is_empty() and g.wave_queue.is_empty() and g.wave_delay>0
		var new_gold:=0
		for crate in g.ammo_drops:
			if crate.get_meta("firehound_max_ammo",false) and not old_gold.has(crate.get_instance_id()): new_gold+=1
		var gold:bool=new_gold==1 and g.ammo_drops.size()<=3
		var alarm:bool=g.firehound_weather.active_round==target and g.firehound_weather.alarm_count==older_alarm+1
		if cleared: g.process_wave(g.wave_delay+.01)
		var next:bool=g.wave==target+1 and not g.wave_actors.is_empty() and not g.wave_actors[0].has_meta("firehound")
		print("DOG ROUND ",target," budget=",n," unique=",seen.size()," hp_only=",only," cleared=",cleared," gold=",gold," alarm=",alarm," normal_next=",next)
		ok=ok and only and seen.size()==expected[target] and cleared and gold and alarm and next
	print("LATER HOUND ROUNDS ",ok)
	quit(0 if ok and g.night_hud==hud else 1)
