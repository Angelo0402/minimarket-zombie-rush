extends SceneTree
func _initialize()->void: call_deferred("run")

func elevation(g)->float:
	var center:=root.get_visible_rect().get_center()
	var ray:Vector3=g.camera.project_ray_normal(center)
	return rad_to_deg(asin(clampf(ray.y,-1.,1.))) if ray.is_finite() else -1000.

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for frame in 1000:
		if not g.intro_playing:break
		await process_frame
	g.set_process(false)
	g.invert_look_y=false
	g.set_look_sensitivity(1.)
	g.pitch=0.
	g.move_camera()
	var neutral:=elevation(g)
	var pos:Vector3=g.player.position
	var yaw:float=g.player.rotation.y
	g.aim(Vector2(70,-1200))
	g.move_camera()
	var high:=elevation(g)
	var still:bool=g.player.position.is_equal_approx(pos) and is_equal_approx(yaw,g.player.rotation.y)
	g.aim(Vector2(0,2400))
	g.move_camera()
	var low:=elevation(g)
	g.invert_look_y=true
	g.aim(Vector2(0,2400))
	g.move_camera()
	var inverted:=elevation(g)
	var ok:=absf(neutral-rad_to_deg(atan(-.136)))<.03 and absf(low-rad_to_deg(atan(-.433)))<.03 and absf(high-89.)<.04 and absf(inverted-89.)<.04 and still
	print("CAMERA CENTER RAY neutral/up/down/inverted ",[neutral,high,low,inverted]," feet fixed ",still," pass ",ok)
	quit(0 if ok else 1)
