extends "res://tests/market_block_smoke.gd"
## Stage once at the old northern road. All subsequent player travel uses
## synthetic touchscreen joystick events and normal production ticks.
const GroundDriver = preload("res://levels/d1_ground_emergence.gd")
const Sight = preload("res://levels/d1_spawn_visibility.gd")
const EMPTY: Array[AABB] = []

func skin_state(actor:Node)->Array:
	var out:Array=[]
	for n in actor.find_children("*","Skeleton3D",true,false):
		out.append(n.get_instance_id())
	for n in actor.find_children("*","GeometryInstance3D",true,false):
		if n.has_meta("wardrobe_visual"): out.append([n.get_instance_id(),n.visible])
	var fit=actor.get_node_or_null("WardrobeFit")
	if fit: out.append(fit.state.duplicate(true))
	return out

func wall(z:float)->bool:
	return int(g.nearest_contact(Vector3(7,1,z),Vector3(12,1,z),true).kind)!=0

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	var player=g.player
	var hud=g.night_hud
	var skin:=skin_state(player)
	var wave:int=g.wave
	g.player.position=Vector3(0,0,109)
	g.yaw=0.0
	var far:=walk(Vector2(0,161),1800)
	var bound:Vector3=g.constrain_move(Vector3(0,0,163.6),Vector3(0,0,163.8))
	var edge:=far and bound.z>=163.79 and int(g.nearest_contact(Vector3(0,1,162),Vector3(0,1,166),true).kind)==0 and int(g.nearest_contact(Vector3(6,1,162),Vector3(6,1,166),true).kind)!=0
	var reach:=walk(Vector2(0,135),900) and walk(Vector2(12,135),500)
	var walls:=wall(130) and not wall(135) and wall(140)
	var stop:=Vector3(7,0,130)
	for i in 60: stop=g.constrain_move(stop,stop+Vector3(.08,0,0))
	var back:=walk(Vector2(0,135),500) and walk(Vector2(0,109),900)
	var same:bool=g==current_scene and hud==g.night_hud and player==g.player and wave==g.wave and skin==skin_state(player) and not skin.is_empty()
	# Stage an isolated queued reinforcement after the traversal. The game
	# chooses its position/entry, then drives its approach with real AI.
	g.player.position=Vector3(0,0,157)
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.assign(["runner"])
	g.horde_delay=0
	for i in 5:
		g.update_horde(1)
		if not g.wave_actors.is_empty(): break
	var safe:=false
	var approach:=false
	if g.wave_actors.size()==1:
		var a:Node3D=g.wave_actors[0]
		var p:=a.position
		var cam:Camera3D=g.camera
		var d:=p.distance_to(player.position)
		var inside:=cam.global_position-cam.global_basis.z*3
		safe=p.z>112 and d>=5.99 and d<=24.01 and (a.has_meta(GroundDriver.ACTIVE) or (Sight.hidden(cam,cam.get_frustum(),inside,p,EMPTY) and Sight.hidden(cam,cam.get_frustum(),inside,p+Vector3.UP*1.4,EMPTY)))
		for i in 180: g.process_wave(1.0/60.0)
		approach=a.position.distance_to(player.position)<d-.5
	# Isolate the off-axis doorway challenge from the local queue test.
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.player.position=Vector3(12,0,137)
	g.spawn_wave_actor("runner",Vector3(5,0,130),0)
	var runner:Node3D=g.wave_actors.back()
	for i in 850:
		g.process_wave(1.0/60.0)
		if runner.position.x>10: break
	var inward:=runner.position.x>10
	var inward_pos:=runner.position
	g.player.position=Vector3(4,0,130)
	for i in 850:
		g.process_wave(1.0/60.0)
		if runner.position.x<7: break
	var outward:=inward and runner.position.x<7
	print("COURT PURSUIT inward=",inward_pos," outward=",runner.position)
	print("NORTH_EXTENSION far/edge=",far,"/",edge," court=",reach," traces=",walls," wall_stop=",stop.x," back=",back," continuity=",same," local_safe=",safe," pursuit=",approach)
	quit(0 if edge and reach and walls and stop.x<8.4 and back and same and safe and approach and outward else 1)
