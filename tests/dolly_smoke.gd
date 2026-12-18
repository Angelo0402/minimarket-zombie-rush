extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_camera_mode(false)
	var hero:Vector3=g.player.position
	var expected:Transform3D=g.camera.transform
	var starts:Array=[]
	for actor in g.wave_actors:
		starts.append(actor.position)
	g.begin_intro()
	g.opening.set_process(false)
	var start:Vector3=g.camera.position
	var visible:=true
	for i in range(197):
		g.opening._process(1.0/60.0)
		var point:=hero+Vector3.UP
		visible=visible and not g.camera.is_position_behind(point)
		visible=visible and root.get_visible_rect().has_point(g.camera.unproject_position(point))
		if i<195:
			visible=visible and g.intro_playing and not g.ui.visible
	var before:Transform3D=g.camera.transform
	g.opening._process(0.05)
	var zombies:bool=g.wave_actors.size()==2 
	for i in range(g.wave_actors.size()):
		zombies=zombies and g.wave_actors[i].position.distance_to(starts[i])>0.7
	var ok:bool=start.distance_to(expected.origin)>2.0 and visible and zombies and not g.intro_playing and g.ui.visible and g.player.position==hero and g.camera.transform.is_equal_approx(expected) and before.origin.distance_to(expected.origin)<0.01 
	print("DOLLY pass=",ok," visible=",visible," zombie approach=",zombies," final pose=",g.camera.transform.is_equal_approx(expected))
	quit(0 if ok else 1)
