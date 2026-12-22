extends SceneTree

const Visibility := preload("res://levels/d1_spawn_visibility.gd")
const Ground := preload("res://levels/d1_ground_emergence.gd")
const EMPTY: Array[AABB] = []

func _initialize() -> void:
	call_deferred("run")

func stage(g) -> void:
	for actor in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.d1_boarded_entry.release_route()
	g.d1_boarded_entry.routed_wave = -1
	g.ground_routed_wave = -1
	g.wave_queue.assign(["walker"])
	g.horde_delay = 0
	g.horde_seen_waits = 0

func local(g, actor:Node3D) -> bool:
	var d := actor.global_position.distance_to(g.player.global_position)
	return d >= 5.99 and d <= 24.01 and actor.global_position.x > 16.0 and not actor.has_meta("d1_window_crossing")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	root.size = Vector2i(1560,720)
	var cam: Camera3D = g.camera
	stage(g)
	g.player.position = Vector3(26,0,135)
	cam.look_at_from_position(Vector3(26,2.5,134),Vector3(26,1,148),Vector3.UP)
	g.update_horde(1)
	var hidden_ok := false
	if g.wave_actors.size()==1:
		var a:Node3D = g.wave_actors[0]
		hidden_ok = local(g,a) and Visibility.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.0,a.global_position,EMPTY)
	stage(g)
	# All local valid sites are now in view. A visible walker must be
	# emerging, not an upright spawn (including when the window slot is free).
	cam.look_at_from_position(Vector3(26,55,135),Vector3(26,0,135),Vector3.FORWARD)
	for i in 4: g.update_horde(1)
	var animated := false
	if g.wave_actors.size()==1:
		var a:Node3D = g.wave_actors[0]
		animated = local(g,a) and a.has_meta(Ground.ACTIVE)
		for t in 75:
			Ground.step(a,1.0/60.0)
		animated = animated and is_instance_valid(a) and not a.has_meta(Ground.ACTIVE) and is_zero_approx(a.get_node("Body").position.y)
	stage(g)
	g.map_boxes.append(AABB(Vector3(-30,-4,63),Vector3(80,12,110)))
	for i in 5: g.update_horde(1)
	var held:bool = g.wave_queue.size()==1 and g.wave_actors.is_empty()
	g.map_boxes.pop_back()
	g.update_horde(1)
	var resumed:bool = g.wave_queue.is_empty() and g.wave_actors.size()==1 and local(g,g.wave_actors[0])
	stage(g)
	g.wave = 2
	g.start_wave()
	var opener_held:bool = g.wave_actors.is_empty() and g.wave_queue.size()==6
	g.update_horde(1)
	var opener:bool = opener_held and g.wave_actors.size()==1 and g.wave_queue.size()==5 and local(g,g.wave_actors[0])
	var specials_ok := true
	for n:int in [5,11]:
		stage(g)
		g.wave=n
		g.start_wave()
		# Camera high overhead sees the whole local grid; neither special can pop in.
		var reserved:int=g.wave_queue.size()
		g.update_horde(1.)
		var deferred:bool=g.wave_actors.is_empty() and g.wave_queue.size()==reserved
		cam.look_at_from_position(Vector3(26,2.5,134),Vector3(26,1,148),Vector3.UP)
		g.update_horde(1.)
		var valid:bool=n==11 and g.wave_actors.is_empty() and g.wave_queue.size()==reserved
		if n==11:
			g.player.position=Vector3(0,0,143)
			cam.look_at_from_position(Vector3(0,2.5,142),Vector3(0,1,155),Vector3.UP)
			g.update_horde(1.)
			deferred=deferred and valid
			valid=false
		if g.wave_actors.size()==1 and g.wave_queue.size()==reserved-1:
			var a:Node3D=g.wave_actors[0]
			var boss:=n==11
			var distance:float=a.position.distance_to(g.player.position)
			valid=a.has_meta("street_boss" if boss else "firehound") and a.position.z>112. and distance>=(10. if boss else 7.) and distance<=24. and Visibility.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.,a.position,g.d1_opaque_spawn_cover,1.55 if boss else 1.1,3.90 if boss else 1.35)
		print("SERVICE YARD wave=",n," reserved=",deferred," hidden_local_actor=",valid)
		specials_ok=specials_ok and deferred and valid
		cam.look_at_from_position(Vector3(26,55,135),Vector3(26,0,135),Vector3.FORWARD)
	print("SERVICE YARD hidden_local=",hidden_ok," visible_local_animated=",animated," blocked_queue_held=",held," resumed=",resumed," opener=",opener)
	quit(0 if hidden_ok and animated and held and resumed and opener and specials_ok else 1)
