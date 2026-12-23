extends SceneTree
## Actual Title -> Play route, scripted inspection with the production HUD,
## touch elevator and normal movement/shooting. Starts near the north tower
## to shorten the recording; no isolated character or scene.
var output:=""
var frame_num:=0
var g
func _initialize()->void:call_deferred("run")
func frame()->void:
	await process_frame
	await RenderingServer.frame_post_draw
func clip(n:int,step:=5)->void:
	for i in n:
		await frame()
		if i%step==0:
			var im:=root.get_texture().get_image()
			if im and not im.is_empty():
				im.resize(640,360,Image.INTERPOLATE_LANCZOS)
				im.save_png(output.path_join("frame_%05d.png"%frame_num))
				frame_num+=1
func walk_to(goal:Vector3,max_frames:int)->bool:
	for i in max_frames:
		var d:Vector3=goal-g.player.position
		d.y=0.
		if d.length()<.18:
			g.stick=Vector2.ZERO;return true
		var local:Vector3=Basis(Vector3.UP,-g.yaw)*d.normalized()
		g.stick=Vector2(local.x,local.z)
		if i%5==0:await clip(1)
		else:await frame()
	g.stick=Vector2.ZERO
	return false
func tap_lift()->bool:
	var lift=g.tower_lift
	if not lift.in_range() or not lift.action.is_visible_in_tree():return false
	var p:Vector2=lift.action.get_global_transform_with_canvas()*(lift.action.size*.5)
	var e:=InputEventScreenTouch.new();e.index=0;e.position=p;e.pressed=true;root.push_input(e,true)
	e=InputEventScreenTouch.new();e.index=0;e.position=p;e.pressed=false;root.push_input(e,true)
	await frame()
	if not lift.riding:return false
	for i in 120:
		if i%5==0:await clip(1)
		else:await frame()
		if not lift.riding:return true
	return false
func run()->void:
	seed(53)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():print("capture needs output dir");quit(1);return
	output=args[0];DirAccess.make_dir_recursive_absolute(output)
	change_scene_to_file("res://menu/title.tscn");await scene_changed
	current_scene.play.pressed.emit();await scene_changed
	g=current_scene
	for i in 1000:
		await frame()
		if not g.intro_playing and not g.wave_actors.is_empty():break
	g.player.position=Vector3(6.8,0,84)
	g.yaw=-PI*.5
	g.player.rotation.y=g.yaw
	g.move_camera()
	await clip(30)
	var walk_ok:bool=await walk_to(Vector3(14.4,0,84),210)
	await clip(12)
	var up:bool=await tap_lift()
	if not walk_ok or not up or not g.tower_lift.upstairs:
		print("CAPTURE FAIL enter ",walk_ok," ",up);quit(1);return
	g.yaw=0.;g.move_camera()
	await clip(90)
	# Aim down the room at the existing live nearest humanoid, using real
	# gameplay camera and fire action. No simulation/HP changes.
	for i in 4:
		var near:Node3D
		var best:=INF
		for a in g.wave_actors:
			if not g.tower_actor_active(a) or a.has_meta(&"d1_ground_elapsed"):continue
			var d:float=a.position.distance_to(g.player.position)
			if d<best:best=d;near=a
		if is_instance_valid(near):
			var aim:Vector3=near.position-g.player.position
			g.yaw=atan2(-aim.x,-aim.z)
			g.move_camera()
			g.fire()
		await clip(30)
	# Return using real walking and actual touchscreen at door.
	var back_to_panel:bool=await walk_to(Vector3(55.53,0,84),160)
	await clip(18)
	var down:bool=await tap_lift()
	if down:
		g.yaw=PI*.5;g.move_camera()
		await walk_to(Vector3(6.7,0,84),210)
		await clip(12)
	print("CAPTURE frames=",frame_num," up=",up," local combat=",g.enemies_downed," return_panel=",back_to_panel," down=",down," wave=",g.wave)
	quit(0 if back_to_panel and down and frame_num>60 else 1)
