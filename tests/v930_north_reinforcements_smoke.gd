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
	return d >= 5.99 and d <= 24.01 and actor.global_position.z >= 64.5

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
	g.player.position = Vector3(0,0,90)
	cam.look_at_from_position(Vector3(0,2.5,89),Vector3(0,1,102),Vector3.UP)
	g.update_horde(1)
	var hidden_ok := false
	if g.wave_actors.size()==1:
		var a:Node3D = g.wave_actors[0]
		hidden_ok = local(g,a) and Visibility.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.0,a.global_position,EMPTY)
	stage(g)
	# All local valid sites are now in view. A visible walker must be
	# emerging, not an upright spawn (including when the window slot is free).
	cam.look_at_from_position(Vector3(0,38,90),Vector3(0,0,90),Vector3.FORWARD)
	for i in 4: g.update_horde(1)
	var animated := false
	if g.wave_actors.size()==1:
		var a:Node3D = g.wave_actors[0]
		animated = local(g,a) and a.has_meta(Ground.ACTIVE)
		for t in 75:
			Ground.step(a,1.0/60.0)
		animated = animated and is_instance_valid(a) and not a.has_meta(Ground.ACTIVE) and is_zero_approx(a.get_node("Body").position.y)
	stage(g)
	g.map_boxes.append(AABB(Vector3(-30,-4,63),Vector3(60,12,110)))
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
	print("NORTH director hidden_local=",hidden_ok," visible_local_animated=",animated," blocked_queue_held=",held," resumed=",resumed," opener=",opener)
	quit(0 if hidden_ok and animated and held and resumed and opener else 1)
