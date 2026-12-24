extends SceneTree

func _initialize()->void:
	call_deferred("run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func run()->void:
	change_scene_to_file("res://levels/open_world.tscn")
	await frames(16)
	var g:Node=current_scene
	if not is_instance_valid(g):
		push_error("open world failed to load")
		quit(1)
		return
	if is_instance_valid(g.swarm):
		for i in range(24):
			g.swarm._process(0.05)
	g.set_process(false)
	_hide_hud(g)
	var cam:=Camera3D.new()
	cam.fov=62
	cam.far=480
	cam.current=true
	g.add_child(cam)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var focus:=_horde_focus(g)
	await _shot(cam,focus+Vector3(3.2,1.8,6.4),focus+Vector3(0,1.2,0),"/opt/cursor/artifacts/open_world_near.png")
	await _shot(cam,focus+Vector3(8.0,4.6,16.0),focus+Vector3(0,1.4,-2.0),"/opt/cursor/artifacts/open_world_mid.png")
	await _shot(cam,Vector3(36.0,22.0,78.0),Vector3(0.0,3.0,8.0),"/opt/cursor/artifacts/open_world_far.png")
	print("OPEN WORLD CAPTURE done")
	quit(0)

func _horde_focus(g:Node)->Vector3:
	if is_instance_valid(g.swarm):
		var live:Array=g.swarm.shootable()
		if not live.is_empty():
			var best:Node3D=live[0]
			var best_d:float=best.position.distance_to(g.player.position)
			for actor:Node3D in live:
				var d:float=actor.position.distance_to(g.player.position)
				if d<best_d:
					best=actor
					best_d=d
			return best.position
	return g.player.position+Vector3(0,0,-6)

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
