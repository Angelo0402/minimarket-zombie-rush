extends SceneTree
func _initialize():
	call_deferred("run")
func fail(reason:String):
	print("FAIL ",reason)
	quit(1)
func travel(lift)->bool:
	var dest:int=1 if lift.upstairs else 2
	lift.action.pressed.emit()
	if not lift.selecting or lift.riding:return false
	lift.choices[dest-1].pressed.emit()
	if not lift.riding or lift.selecting:return false
	for i in 400:
		await process_frame
		if not lift.riding: return true
	return false
func run():
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1200:
		if not g.intro_playing and not g.wave_queue.is_empty() and not g.wave_actors.is_empty(): break
		await process_frame
	if g.wave_queue.is_empty() or g.wave_actors.is_empty(): return fail("empty baseline")
	var wave:int=g.wave
	var counts:Dictionary={}
	for a in g.wave_actors: counts[a.get_meta("kind")]=int(counts.get(a.get_meta("kind"),0))+1
	for k in g.wave_queue: counts[k]=int(counts.get(k,0))+1
	var kills_before:int=g.enemies_downed
	var p=g.player
	var hud=g.night_hud
	g.player.position=Vector3(14.5,0,84)
	var lift=g.tower_lift
	if not await travel(lift) or not lift.upstairs or g.wave!=wave: return fail("ascent")
	var seen:Dictionary={}
	for i in 3600:
		if g.wave!=wave: break
		for a in g.wave_actors.duplicate():
			if not is_instance_valid(a) or a.global_position.x<54 or a.global_position.x>66 or a.global_position.z<73 or a.global_position.z>96: continue
			if a.has_meta(&"d1_ground_elapsed"): continue
			var id:int=a.get_instance_id()
			var kind:String=a.get_meta("kind")
			var n:int=g.enemies_downed
			g.hit_wave_enemy(a,a.global_position+Vector3.UP,999)
			if g.enemies_downed==n: continue
			g.hit_wave_enemy(a,a.global_position+Vector3.UP,999)
			if g.enemies_downed!=n+1 or seen.has(id): return fail("duplicate kill")
			seen[id]=kind
			counts[kind]=int(counts.get(kind,0))-1
		await process_frame
	print("upstairs local kills=",seen.size()," remaining by kind=",counts," wave=",g.wave)
	if seen.is_empty(): return fail("no local live enemy")
	for n in counts.values():
		if n!=0: return fail("lost or duplicated wave slot")
	if g.wave!=wave+1 or g.enemies_downed-kills_before!=seen.size(): return fail("round stalled or unexpected kills")
	if not await travel(lift) or lift.upstairs: return fail("cannot descend")
	if g!=current_scene or g.player!=p or g.night_hud!=hud or p.position.distance_to(Vector3(14.5,0,84))>1: return fail("session changed on return")
	print("PASS arcade wave roundtrip")
	quit(0)
