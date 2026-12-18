extends "res://tests/day_chapter_smoke.gd"

func route_to(z:float,x:float)->bool:
	while absf(g.player.position.z-z)>30:
		if not await steer(Vector2(0,g.player.position.z+signf(z-g.player.position.z)*28)):return false
	if not await steer(Vector2(0,z)):return false
	return await steer(Vector2(x,z))

func run()->void:
	root.size=Vector2i(1170,540)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	g.intro_playing=false
	g.player.position=Vector3(0,0,60.8)
	g.set_camera_mode(true)
	var before=state()
	var bank=get_meta("run_checkpoint",{}).duplicate(true)
	var night=g.get_world_3d().environment
	key(KEY_E)
	checks.enter=await wait_side(true)
	if not checks.enter or not is_instance_valid(g.riverfront_mission):
		print(checks)
		quit(1)
		return
	var day=g.get_world_3d().environment
	var m=g.riverfront_mission
	for point in [m.TARGET,m.RETURN]:
		var z:float=point.z-1.58
		g.set_camera_mode(true)
		checks[str(z)]=await route_to(z,point.x)
		g.set_camera_mode(false)
		g.yaw=PI
		g.pitch=-0.03
		g.move_camera(1)
		m.update_prompt()
		checks["shown"+str(z)]=m.shown
		checks["day"+str(z)]=day!=night and g.day_chapter_active and g.get_world_3d().environment==day
		gamepad(JOY_BUTTON_Y)
		checks["phase"+str(z)]=m.phase()==(1 if point==m.TARGET else 2)
		g.set_camera_mode(true)
		checks["left"+str(z)]=await steer(Vector2(0,z))
	checks.filed=m.phase()==2
	checks.return_walk=await route_to(66,0)
	gamepad(JOY_BUTTON_Y)
	checks.night=await wait_side(false)
	checks.restored=state()==before and get_meta("run_checkpoint",{})==bank and g.get_world_3d().environment==night
	print(checks)
	quit(1 if checks.values().has(false) else 0)
