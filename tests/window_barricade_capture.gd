extends SceneTree
## GIF PRUEBA ventana: tabla sube del piso, 4 clavos, +$10. Xvfb no-headless.
const Barricade:=preload("res://coop/window_barricade.gd")
func _initialize()->void: call_deferred("run")
func box(parent:Node3D,pos:Vector3,dim:Vector3,c:Color)->void:
	var mi:=MeshInstance3D.new(); var g:=BoxMesh.new(); g.size=dim; mi.mesh=g
	var m:=StandardMaterial3D.new(); m.albedo_color=c; mi.material_override=m; mi.position=pos; parent.add_child(mi)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1: quit(2); return
	var world:=Node3D.new(); root.add_child(world)
	var env:=WorldEnvironment.new(); var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR; e.background_color=Color("#0a0e1a"); e.ambient_light_energy=0.7
	env.environment=e; world.add_child(env)
	var light:=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-50,-30,0); world.add_child(light)
	box(world,Vector3(0,-0.05,0),Vector3(8,0.1,8),Color("#232733")) # piso
	box(world,Vector3(-2.2,1.5,-0.15),Vector3(2.4,3,0.3),Color("#3a2f3f"))
	box(world,Vector3(2.2,1.5,-0.15),Vector3(2.4,3,0.3),Color("#3a2f3f"))
	box(world,Vector3(0,2.75,-0.15),Vector3(2.2,0.7,0.3),Color("#3a2f3f"))
	box(world,Vector3(0,0.35,-0.15),Vector3(2.2,0.7,0.3),Color("#3a2f3f"))
	var b=Barricade.new(); world.add_child(b)
	var cam:=Camera3D.new(); cam.position=Vector3(1.4,1.7,4.6); world.add_child(cam); cam.look_at(Vector3(0,1.15,0))
	var label:=Label.new(); label.text="PRUEBA  Repair +$10"; label.position=Vector2(30,24)
	label.add_theme_font_size_override("font_size",34); root.add_child(label)
	for i in 5: await process_frame
	b.tear_board() # zombie rompe una: quedan 1, repara a 2
	for i in 8: await process_frame
	b.repair(1)
	for i in 55:
		await process_frame
		root.get_texture().get_image().save_png("%s/%03d.png"%[args[0],i])
	var nails_ok:bool=b.nail_nodes[2].size()==4 and b.nail_nodes[2].all(func(n): return n.visible)
	var ok:bool=b.boards==3 and b.wallet(1)==10 and b.cash_cue_count==1 and b.nail_cue_count==4 and nails_ok
	print("WINDOW CAPTURE boards=",b.boards," wallet=",b.wallet(1)," nails=",b.nail_cue_count," cash=",b.cash_cue_count," ok=",ok)
	quit(0 if ok else 1)
