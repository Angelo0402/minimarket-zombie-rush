extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g:Node=load("res://main.tscn").instantiate()
	g.district=6
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	var ok:=true
	for x:float in [-5.72,0.,5.72]:
		for i in range(101):
			var p:=Vector3(x,0,18.30-i*0.25)
			if g.constrain_move(p+Vector3(0,0,0.13),p).distance_to(p)>0.01:
				ok=false
	var cabinet:=Vector3(3.88,0,-3.55)
	var old:=Vector3(2.9,0,-3.55)
	var point:Vector3=g.constrain_move(old,cabinet)
	var impact:Dictionary=g.nearest_contact(old+Vector3.UP*0.65,cabinet+Vector3.UP*0.65)
	var reserved:=true
	g.player.position=Vector3(0,0,-5)
	g.wave_actors.clear()
	for p:Vector3 in [Vector3(-4.4,0,10.7),Vector3(4.4,0,10.7),Vector3(-4.3,0,15.9),Vector3(4.3,0,15.9),Vector3(-4.4,0,18.6),Vector3(4.4,0,18.6),Vector3(0,0,10.2),Vector3(0,0,18.5),Vector3(0,0,14.3)]:
		reserved=reserved and g.horde_site_clear(p)
	ok=ok and point.distance_to(cabinet)>0.1 and int(impact.kind)==1 and reserved
	print("ARCADE_ROUTES ok=",ok," reserve_spawn=",reserved," cabinet_move=",point," projectile=",impact.kind)
	quit(0 if ok else 3)
