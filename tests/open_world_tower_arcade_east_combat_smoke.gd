extends SceneTree
## Real director, upstairs gameplay and native pursuit. Player is staged at
## street panel, then moved only through production constrain_move upstairs.
const L=preload("res://levels/open_world_tower_landing.gd")
func _initialize():run.call_deferred()
func fail(s:String):
	print("ARCADE_EAST FAIL ",s)
	quit(1)
func run():
	seed(6605)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 900:
		if not g.intro_playing and not g.wave_queue.is_empty():break
		await process_frame
	var hud=g.night_hud
	g.player.position=Vector3(14.5,0,84)
	if not g.tower_lift.request_floor(2):return fail("request")
	for i in 150:
		await process_frame
		if not g.tower_lift.riding:break
	var wave:int=g.wave
	var queue_at_east:int=g.wave_queue.size()
	for dest:Vector3 in [Vector3(57.2,0,84.9),Vector3(67.4,0,84.9),Vector3(67.4,0,83.1)]:
		g.player.position=g.constrain_move(g.player.position,dest)
		if g.player.position.distance_to(dest)>.04:return fail("old wall or gap blocks player: "+str(g.player.position))
	var blocked:Vector3=g.constrain_move(g.player.position,Vector3(70.4,0,83.1))
	if blocked.x>68.43 or blocked.x<68.:return fail("east cabinet collision "+str(blocked))
	var prior:Dictionary={}
	for a in g.wave_actors:prior[a.get_instance_id()]=true
	var actor:Node3D
	var traversed:=false
	var old:=Vector3.ZERO
	var health:int=g.health
	for frame in 3200:
		for a in g.wave_actors.duplicate():
			if not is_instance_valid(a):continue
			if actor==null and not prior.has(a.get_instance_id()) and a.position.x<61.9 and g.wave_queue.size()<queue_at_east:
				actor=a
				old=a.position
				health=g.health
			if a!=actor:
				if not a.has_meta("d1_ground_elapsed"):g.hit_wave_enemy(a,a.position+Vector3.UP,999)
				continue
			if g.tower_floor_id()!=2 or not g.tower_actor_active(a) or a.get_meta("tower_floor_id",0)!=2:return fail("sector leaked")
			if not L.valid(a.position):return fail("wall/cabinet penetrated at "+str(a.position))
			# The resolver slides x then z. Inspect inter-frame sweeps against physical cabinet geometry (the extra character radius is checked at each endpoint).
			for j in range(1,5):
				var p:=old.lerp(a.position,j*.25)
				for c:Vector2 in L.CABINETS:
					if absf(p.x-c.x)<.55 and absf(p.z-c.y)<.57:return fail("crossed solid: "+str(p))
			if old.x<62.8 and a.position.x>=62.8:traversed=true
			old=a.position
			if g.health<health:
				if not traversed or a.position.x<64 or g.wave!=wave or g.night_hud!=hud:return fail("bad contact/state")
				print("ARCADE_EAST PASS, west→east, queue ",queue_at_east,"→",g.wave_queue.size()," contact ",health,"→",g.health," actor at ",a.position," HUD/wave retained")
				quit(0)
				return
		await process_frame
	return fail("no valid pursuit/contact; last pos "+str(old)+" crossed="+str(traversed))
