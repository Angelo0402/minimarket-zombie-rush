extends SceneTree
## Staged in-engine evidence. Native input/behavior assertions live in smoke tests.
var output:String

func _initialize()->void: call_deferred("run")

func freeze(g:Node3D)->void:
	g.set_process(false)
	g.intro_playing=false
	g.banner.hide()
	for a:Node3D in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.0

func snap(file:String)->void:
	for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output.path_join(file+".png"))==OK)

func run()->void:
	output=OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g:Node3D=current_scene
	freeze(g)
	var m:Node3D=g.riverfront_mission
	g.player.position=Vector3(m.TARGET.x,0,m.TARGET.z-1.58)
	g.yaw=PI
	g.pitch=-0.03
	g.day_exteriors.refresh_zone(g.player.position.z)
	g.set_camera_mode(false)
	g.move_camera()
	m.update_prompt()
	assert(m.phase()==0 and m.shown and m.card.visible)
	await snap("01_R4_pickup")
	var y:=InputEventKey.new()
	y.pressed=true
	y.keycode=KEY_Y
	root.push_input(y,true)
	assert(m.phase()==1 and not m.card.visible)
	g.player.position=Vector3(m.RETURN.x,0,m.RETURN.z-1.58)
	g.day_exteriors.refresh_zone(g.player.position.z)
	g.move_camera()
	g.refresh()
	m.update_prompt()
	assert(m.shown)
	await snap("02_R4_return")
	change_scene_to_file("res://levels/service_lot.tscn")
	await scene_changed
	g=current_scene
	freeze(g)
	g.player.position=Vector3(0,0,15.7)
	g.yaw=0.0
	g.pitch=0.035
	g.set_camera_mode(false)
	g.box(g,Vector3(0,0.8,13.28),Vector3(3.2,1.6,0.54),g.mat(Color("#926333")))
	g.spawn_wave_actor("walker",Vector3(0,0,11.3),0)
	g.wave_actors.back().set_meta("swing",0.0)
	var approached:=false
	for i in range(400):
		g.process_wave(1.0/60.0)
		if absf(g.wave_actors.back().position.x)>1.75 and g.wave_actors.back().position.z>13.4:
			approached=true
			break
	assert(approached)
	g.move_camera()
	await snap("03_walker_detour")
	print("V43_STAGED_GODOT_CAPTURE 3 actual screenshots")
	quit()
