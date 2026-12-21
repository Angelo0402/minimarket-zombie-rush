extends SceneTree
const Visibility := preload("res://levels/d1_spawn_visibility.gd")
const NONE: Array[AABB] = []

func _initialize() -> void:
	call_deferred("run")

func set_camera(cam: Camera3D, eye: Vector3, toward: Vector3) -> void:
	cam.look_at_from_position(eye,toward,Vector3.UP)

func hidden(cam: Camera3D, site: Vector3, cover: Array[AABB]) -> bool:
	return Visibility.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.0,site,cover)

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var frames := 0
	while g.intro_playing and frames < 1000:
		await process_frame
		frames += 1
	root.size = Vector2i(1560,720)
	var cam: Camera3D = g.camera
	if not cam:
		quit(1)
		return
	set_camera(cam,Vector3(0,1,0),Vector3(0,1,1))
	var far_visible := not hidden(cam,Vector3(0,0,19.0),NONE)
	var hidden_behind := hidden(cam,Vector3(0,0,-10),NONE)
	var edge_x := tan(deg_to_rad(cam.fov*0.5))*13.0*(1560.0/720.0)
	var clipped_head := not hidden(cam,Vector3(edge_x,0,13),NONE)
	var outside_edge := hidden(cam,Vector3(edge_x+4.0,0,13),NONE)
	set_camera(cam,Vector3(-10,1.5,1.5),Vector3(-4,1.0,1.5))
	var wall_hides := hidden(cam,Vector3(-4.0,0,1.5),g.d1_opaque_spawn_cover)
	set_camera(cam,Vector3(-3.9,1.55,13),Vector3(-3.9,1.0,8))
	var boards_only: bool = not g.d1_opaque_spawn_cover.has(g.d1_boarded_entry.BOARD_BLOCK)
	# Stage the real D1 director while watching the street; the window already
	# used its slot this wave. This uses actual candidate/cap/queue code.
	for actor: Node3D in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.assign(["walker"])
	g.d1_boarded_entry.release_route()
	g.d1_boarded_entry.routed_wave = g.wave
	g.ground_routed_wave = g.wave
	g.player.position = Vector3(0,0,28)
	g.horde_delay = 0.0
	g.horde_seen_waits = 0
	set_camera(cam,Vector3(0,4.1,30),Vector3(0,0.8,14.5))
	var first: Dictionary = g.d1_reinforcement_site(Vector3.INF,false)
	g.update_horde(0.4)
	var retry1: bool = g.wave_queue.size() == 1 and g.wave_actors.is_empty()
	g.update_horde(0.4)
	var retry2: bool = g.wave_queue.size() == 1 and g.wave_actors.is_empty()
	g.update_horde(0.4)
	var fallback: bool = g.wave_queue.is_empty() and g.wave_actors.size()==1 and g.wave_actors[0].has_meta(&"d1_ground_elapsed")
	var passed:bool = far_visible and hidden_behind and clipped_head and outside_edge and wall_hides and boards_only and not first.site.is_finite() and retry1 and retry2 and fallback
	print("VISIBILITY far=",far_visible," behind=",hidden_behind," edge=",clipped_head," outside=",outside_edge," wall=",wall_hides," excludes_board=",boards_only," first_hidden=",first.site," retry=",retry1,"/",retry2," ground_fallback=",fallback," pass=",passed)
	quit(0 if passed else 1)
