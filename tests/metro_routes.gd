extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g:Node=load("res://main.tscn").instantiate()
	g.district=7
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	var safe:=true
	var left_is_solid:bool=int(g.nearest_contact(Vector3(-6.1,0.85,1.0),Vector3(-9.1,0.85,1.0)).kind)==1
	var right_is_solid:bool=int(g.nearest_contact(Vector3(6.1,0.85,1.0),Vector3(8.1,0.85,1.0)).kind)==1
	for top in [false,true]:
		g.set_camera_mode(top)
		for x:float in [-5.72,0.,5.72]:
			for i in range(101):
				var p:=Vector3(x,0,18.30-i*0.25)
				var cam_point:Vector3=g.player.position
				g.player.position=p
				g.move_camera()
				safe=safe and g.player.position.is_finite() and cam_point.is_finite() and g.camera.position.is_finite()
				safe=safe and g.constrain_move(p+Vector3(0,0,0.13),p).distance_to(p)<0.01
	var reserved:=true
	g.player.position=Vector3(0,0,-5)
	g.wave_actors.clear()
	for p:Vector3 in [Vector3(-4.4,0,10.7),Vector3(4.4,0,10.7),Vector3(-4.3,0,15.9),Vector3(4.3,0,15.9),Vector3(-4.4,0,18.6),Vector3(4.4,0,18.6),Vector3(0,0,10.2),Vector3(0,0,18.5),Vector3(0,0,14.3)]:
		reserved=reserved and g.horde_site_clear(p)
	var spawn:=Vector3(0,0,16.1)
	var chest:=Vector3(-2.3,0,15.1)
	var start_and_chest:bool=g.constrain_move(spawn,chest).distance_to(chest)<0.01
	var ok:bool=safe and left_is_solid and right_is_solid and reserved and start_and_chest
	print("METRO_ROUTES ok=",ok," three_lanes_both_views=",safe," reserve_nine=",reserved," train_walls_shot=",left_is_solid and right_is_solid," start_chest=",start_and_chest)
	quit(0 if ok else 3)
