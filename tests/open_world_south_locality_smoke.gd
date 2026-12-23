extends SceneTree
const Block=preload("res://levels/market_block_expansion.gd")
const Visibility=preload("res://levels/d1_spawn_visibility.gd")
var g
var ok:=true
func _initialize()->void:call_deferred("run")
func clear_actors()->void:
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
func check_actor(a:Node3D,kind:String)->bool:
	var c:Camera3D=g.camera
	var s:=1.54 if kind=="brute" else 1.
	var hidden:=Visibility.hidden(c,c.get_frustum(),c.global_position-c.global_basis.z*3.,a.position,g.d1_opaque_spawn_cover,Visibility.HALF_WIDTH*s,Visibility.HEIGHT*s)
	var d:float=g.player.position.distance_to(a.position)
	var rising:=a.has_meta("d1_ground_elapsed")
	print("LOCALITY ",kind," player=",g.player.position," site=",a.position," meters=",d," hidden=",hidden," emerging=",rising)
	return d>=4. and d<=24. and (hidden or rising) and (g.d1_boarded_entry.actor!=a)
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing:break
		await process_frame
	ok=g.endless_open_world and not g.intro_playing
	g.set_process(false)
	root.size=Vector2i(1560,720)
	for site in [Vector3(-10.45,0,35.45),Vector3(10.2,0,47.4),Vector3(-2.8,0,58.4),Vector3(0,0,64.49)]:
		clear_actors()
		g.player.position=site
		g.yaw=0.
		g.move_camera(1.)
		g.wave=3
		g.start_wave()
		var expected:Array=["walker","runner","brute"]
		var queued:Array=g.wave_queue.duplicate()
		ok=ok and g.wave_actors.is_empty() and queued.slice(0,3)==expected
		for kind in expected:
			for i in 6:
				g.horde_delay=0.
				g.update_horde(.4)
				if not g.wave_actors.is_empty():break
			ok=ok and g.wave_actors.size()==1
			for a in g.wave_actors:
				ok=check_actor(a,kind) and a.get_meta("kind")==kind and ok
			clear_actors()
		ok=ok and g.wave_queue==queued.slice(3) and g.horde_spawned==3
		for kind in ["walker","runner","brute"]:
			clear_actors()
			g.wave_queue.assign([kind,"runner"])
			g.horde_seen_waits=0
			for i in 6:
				g.horde_delay=0.
				g.update_horde(.4)
				if not g.wave_actors.is_empty():break
			ok=(g.wave_actors.size()==1 and g.wave_queue==["runner"]) and ok
			for a in g.wave_actors:ok=check_actor(a,kind) and ok
	# Hold all but an exposed, authored plaza point using temporary occupancy.
	for kind in ["walker","runner","brute"]:
		clear_actors()
		g.player.position=Vector3(3.3,0,52.8)
		g.yaw=PI
		g.move_camera(1.)
		var target:=Vector3(5.8,0,60.)
		var c:Camera3D=g.camera
		var scale_factor:=1.54 if kind=="brute" else 1.
		if Visibility.hidden(c,c.get_frustum(),c.global_position-c.global_basis.z*3.,target,g.d1_opaque_spawn_cover,Visibility.HALF_WIDTH*scale_factor,Visibility.HEIGHT*scale_factor):
			g.yaw=0.
			g.move_camera(1.)
		var hidden:=Visibility.hidden(c,c.get_frustum(),c.global_position-c.global_basis.z*3.,target,g.d1_opaque_spawn_cover,Visibility.HALF_WIDTH*scale_factor,Visibility.HEIGHT*scale_factor)
		var boxes:int=g.map_boxes.size()
		for wp in Block.WAYPOINTS:
			var point:Vector3=Block.point(wp)
			if point!=target:g.map_boxes.append(AABB(point-Vector3(.03,0,.03),Vector3(.06,4,.06)))
		g.map_boxes.append(AABB(target-Vector3(.03,0,.03),Vector3(.06,4,.06)))
		g.wave_queue.assign([kind,"runner"])
		g.horde_seen_waits=0
		g.horde_delay=0.
		for i in 5:g.update_horde(.4)
		var blocked:bool=g.wave_actors.is_empty() and g.wave_queue==[kind,"runner"]
		g.map_boxes.pop_back()
		g.update_horde(.4)
		var spawned:bool=g.wave_actors.size()==1 and g.wave_queue==["runner"]
		while g.map_boxes.size()>boxes:g.map_boxes.pop_back()
		var passed:bool=blocked and spawned and not hidden
		if spawned:
			var a:Node3D=g.wave_actors[0]
			passed=passed and a.position.is_equal_approx(target) and a.has_meta("d1_ground_elapsed")
			var hp:int=a.get_meta("hp")
			var cash:int=g.money
			var frames:=0
			g.horde_delay=1000.
			while a.has_meta("d1_ground_elapsed") and frames<80:
				g.hit_wave_enemy(a,a.position+Vector3.UP,999)
				g.process_wave(1./60.)
				frames+=1
			passed=passed and frames==68 and a.get_meta("hp")==hp and g.money==cash and g.wave_actors==[a]
			print("PLAZA VISIBLE ",kind," blocked=",blocked," hidden=",hidden," frames=",frames," pass=",passed)
		else:print("PLAZA no spawn ",kind," hidden=",hidden)
		ok=ok and passed
	print("SOUTH LOCALITY PASS=",ok)
	quit(0 if ok else 1)
