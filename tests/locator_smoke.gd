extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var tracker=g.ui.get_node("LastZombieLocator")
	var camera:Camera3D=g.camera
	var no_group:bool=tracker.locate().is_zero_approx()
	var a:Node3D=g.wave_actors.pop_back()
	a.free()
	var z:Node3D=g.wave_actors[0]
	camera.position=Vector3(0,2,18)
	camera.look_at(Vector3(0,2,8))
	z.position=Vector3(-40,0,10)
	var no_queue:bool=tracker.locate().is_zero_approx()
	g.wave_queue.clear()
	var left:bool=tracker.locate().x < -0.75
	z.position=Vector3(40,0,10)
	var right:bool=tracker.locate().x > 0.75
	z.position=Vector3(0,0,24)
	var behind:bool=tracker.locate().y > 0.9
	paused=true
	var no_pause:bool=tracker.locate().is_zero_approx()
	paused=false
	g.intro_playing=true
	var no_intro:bool=tracker.locate().is_zero_approx()
	g.intro_playing=false
	g.changing_map=true
	var no_loading:bool=tracker.locate().is_zero_approx()
	g.changing_map=false
	g.wave_cleared=true
	var no_clear:bool=tracker.locate().is_zero_approx()
	g.wave_cleared=false
	if DisplayServer.get_name()!="headless":
		g.move_camera()
		g.refresh()
		g.banner.hide()
		z.position=Vector3(9,0,20)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("../Minimarket_V21_Tracker_Test.png")
	z.position=Vector3(0,0,8)
	var no_visible:bool=tracker.locate().is_zero_approx()
	z.position=Vector3(-40,0,10)
	z.set_meta("hp",0)
	var no_dead:bool=tracker.locate().is_zero_approx()
	var results: Array[bool]=[no_group,no_queue,left,right,behind,no_pause,no_intro,no_loading,no_clear,no_visible,no_dead]
	print("LOCATOR ",results)
	quit(1 if results.has(false) else 0)
