extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var p:=Vector3(0,0,65.5)
	var furthest:=p
	for i in 1200:
		p=g.constrain_move(p,p+Vector3(0,0,.05))
		furthest=p
	# An actual north building remains physically solid; the fake decorative
	# facade (formerly centered z91.4) must no longer overlap a walkable street.
	var at_wall:=Vector3(-5.,0,71.5)
	for i in 100:at_wall=g.constrain_move(at_wall,at_wall+Vector3(-.05,0,0))
	var ok:bool=g.has_node("OpenWorldNorth") and not g.has_node("MercerNorthSkyline") and furthest.z>125.4 and at_wall.x>-8.2 and at_wall.x<-7.5
	print("NORTH visual skyline removed=",not g.has_node("MercerNorthSkyline")," road=",furthest," solid wall=",at_wall," pass=",ok)
	quit(0 if ok else 1)
