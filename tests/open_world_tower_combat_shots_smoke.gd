extends SceneTree
func _initialize()->void:
	call_deferred("run")
func fail(msg:String)->void:
	print("FAIL arcade combat shots: ",msg)
	quit(1)
func ride(lift)->bool:
	if not lift.request():return false
	for i in 120:
		await process_frame
		if not lift.riding:return true
	return false
func run()->void:
	seed(1984)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing and not g.wave_actors.is_empty():break
		await process_frame
	var lift=g.tower_lift
	g.player.position=Vector3(14.5,0,84)
	g.horde_delay=999.
	var old:Dictionary={}
	for a in g.wave_actors:
		old[a.get_instance_id()]=int(a.get_meta("hp"))
		a.set_meta("speed",0.)
		a.set_meta("swing",500.)
	if old.is_empty():return fail("no baseline enemy")
	if not await ride(lift) or not lift.upstairs:return fail("upstairs")
	for i in 80:await process_frame
	for a in g.wave_actors:
		if not old.has(a.get_instance_id()) or a.get_meta("hp")!=old[a.get_instance_id()] or not bool(a.get_meta(&"tower_arcade_actor",false)):return fail("actor or HP changed in lift")
	# Stage one existing actor in direct corridor; all runtime shooting code is real.
	var target:Node3D=g.wave_actors[0]
	g.player.position=Vector3(59.5,0,84.)
	g.yaw=0.
	g.pitch=0.
	g.player.rotation.y=0.
	target.position=Vector3(60.2176,0,79.7)
	target.set_meta("hp",3)
	target.set_meta("speed",0.)
	for i in range(1,g.wave_actors.size()):
		g.wave_actors[i].position=Vector3(60.5,0,91.+float(i)*.25)
	g.move_camera()
	var cover:Dictionary=g.nearest_contact(Vector3(60.2176,1,83.9),Vector3(60.2176,1,73.0))
	if cover.kind!=2 or cover.actor!=target:return fail("local corridor target not traceable")
	var old_seam:Dictionary=g.nearest_contact(Vector3(59.5,1,84.),Vector3(66,1,84.),true)
	if old_seam.kind!=0:return fail("old east wall still blocks shots")
	var wall:Dictionary=g.nearest_contact(Vector3(59.5,1,84.),Vector3(72,1,84.),true)
	if wall.kind!=1 or absf(float(wall.point.x)-70.42)>.02:return fail("new arcade wall not solid to shots")
	var center:=root.get_visible_rect().size*.5
	print("camera=",g.camera.position," ray=",g.camera.project_ray_normal(center)," contact=",g.nearest_contact(g.camera.project_ray_origin(center),g.camera.project_ray_origin(center)+g.camera.project_ray_normal(center)*31.0)," target=",target.position)
	var ammo:int=g.pistol_ammo
	var start_hp:int=target.get_meta("hp")
	g.fire_cd=0.
	g.fire()
	if g.pistol_ammo!=ammo-1:return fail("pistol blocked upstairs")
	for i in 70:await process_frame
	if int(target.get_meta("hp"))>=start_hp:return fail("actual shot did not damage local zombie")
	# Transfer out/back with still-live identity and post-hit HP, not a reset.
	var id:=target.get_instance_id()
	var hp:int=target.get_meta("hp")
	var wave:int=g.wave
	g.player.position=Vector3(55.55,0,84)
	if not await ride(lift) or lift.upstairs:return fail("door exit")
	if not g.wave_actors.has(target) or target.get_instance_id()!=id or target.get_meta("hp")!=hp or target.get_meta(&"tower_arcade_actor",false):return fail("return lost actor")
	if g.wave!=wave:return fail("round changed on ride")
	if not await ride(lift) or not lift.upstairs:return fail("second board")
	if not g.wave_actors.has(target) or target.get_instance_id()!=id or target.get_meta("hp")!=hp or not target.get_meta(&"tower_arcade_actor",false):return fail("returning arcade lost actor")
	print("PASS arcade combat shots: actual handgun damage, wall block, repeated rides retain wounded actor")
	quit(0)
