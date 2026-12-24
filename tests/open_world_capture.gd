extends SceneTree

func _initialize()->void:
	call_deferred("run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func run()->void:
	change_scene_to_file("res://levels/open_world.tscn")
	await frames(10)
	var g:Node=current_scene
	if not is_instance_valid(g):
		push_error("open world failed to load")
		quit(1)
		return
	g.set_process(false)
	_hide_hud(g)
	var cam:=Camera3D.new()
	cam.fov=62
	cam.far=480
	cam.current=true
	g.add_child(cam)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	await _shot(cam,Vector3(0.0,2.1,13.5),Vector3(0.0,2.4,-1.5),"/opt/cursor/artifacts/open_world_near.png")
	await _shot(cam,Vector3(0.0,6.5,40.0),Vector3(0.0,3.0,0.0),"/opt/cursor/artifacts/open_world_mid.png")
	await _shot(cam,Vector3(55.0,46.0,125.0),Vector3(0.0,8.0,0.0),"/opt/cursor/artifacts/open_world_far.png")
	print("OPEN WORLD CAPTURE done")
	quit(0)

func _hide_hud(g:Node)->void:
	if is_instance_valid(g.ui):
		g.ui.hide()
	if is_instance_valid(g.night_hud):
		g.night_hud.hide()
	if is_instance_valid(g.mobile_combat_hud):
		g.mobile_combat_hud.hide()
	if is_instance_valid(g.fire_controls):
		g.fire_controls.hide()
	if is_instance_valid(g.pause_panel):
		g.pause_panel.visible=false
	var atmosphere:Node=g.find_child("NightDistrictAtmosphere",true,false)
	if is_instance_valid(atmosphere):
		atmosphere.hide()

func _shot(cam:Camera3D, from:Vector3, look:Vector3, path:String)->void:
	cam.global_position=from
	cam.look_at(look,Vector3.UP)
	await frames(4)
	await RenderingServer.frame_post_draw
	var img:Image=root.get_viewport().get_texture().get_image()
	if img==null:
		push_error("no viewport image for "+path)
		return
	img.save_png(path)
	print("saved ",path," ",img.get_width(),"x",img.get_height())
