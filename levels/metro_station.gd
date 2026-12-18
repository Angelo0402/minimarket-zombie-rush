extends RefCounted

# D7 roofless cutaway. Main AABBs for carriage and station perimeter stay
# outside traversal; every sign, stripe, window and rail is cosmetic.
static func build(g:Node3D, world:WorldEnvironment)->void:
	var sky:=world.environment
	sky.background_color=Color("#14282b")
	sky.ambient_light_color=Color("#c5dccb")
	sky.ambient_light_energy=0.76
	var art:=Node3D.new()
	art.name="MetroStationVisuals"
	g.add_child(art)
	var tile:Material=g.mat(Color("#605f54"),0.68)
	var grout:Material=g.mat(Color("#484f4b"),0.86)
	var dust:Material=g.mat(Color("#505950"),0.77)
	var slate:Material=g.mat(Color("#263631"),0.69)
	var jade:Material=g.mat(Color("#42796b"),0.63)
	var green:Material=g.mat(Color("#2c5b51"),0.61)
	var shell:Material=g.mat(Color("#b7beb2"),0.34,0.0,0.18)
	var steel:Material=g.mat(Color("#758981"),0.54,0.0,0.28)
	var wall:Material=g.mat(Color("#a9b3a2"),0.70)
	var glass:Material=g.mat(Color("#273c39"),0.28,0.06)
	var ivory:Material=g.arcade_glow(Color("#e6edc3"))
	var route:Material=g.arcade_glow(Color("#a6e8bc"))
	var yellow:Material=g.mat(Color("#d9b966"),0.66,0.12)
	var track_edge:= -7.29
	g.box(art,Vector3(0,-0.124,5.99),Vector3(14.62,0.217,27.1),grout)
	var tiles:Array[Vector3]=[]
	for r in range(24):
		for c in range(12):
			tiles.append(Vector3((c-5.5)*1.176,-0.023,-7.19+r*1.137))
	_batch(art,tiles,Vector3(1.160,0.021,1.122),tile)
	g.box(art,Vector3(-6.86,0.004,6.00),Vector3(0.45,0.014,26.76),yellow)
	g.box(art,Vector3(track_edge-0.145,-0.123,5.98),Vector3(0.28,0.21,27.1),slate)
	var dots:Array[Vector3]=[]
	for i in range(56):
		for col in range(2):
			dots.append(Vector3(-6.96+0.20*col,0.016,-7.10+0.47*i))
	_batch(art,dots,Vector3(0.057,0.018,0.074),slate)
	g.box(art,Vector3(-8.80,-0.33,5.7),Vector3(2.72,0.17,28.4),slate)
	var sleepers:Array[Vector3]=[]
	for i in range(52):
		sleepers.append(Vector3(-8.72,-0.218,-7.33+0.52*i))
	_batch(art,sleepers,Vector3(2.21,0.09,0.15),dust)
	for x:float in [-8.15,-9.32]:
		g.box(art,Vector3(x,-0.125,5.5),Vector3(0.10,0.14,27.5),steel)
	for z:float in [-2.5,10.48]:
		_carriage(g,art,z,shell,steel,green,glass,ivory,route,slate)
	# Opposite platform wall and columns behind the normal x=7.3 boundary.
	g.box(g,Vector3(7.65,1.62,5.8),Vector3(0.57,3.24,27.2),wall)
	g.box(art,Vector3(7.34,0.25,5.8),Vector3(0.065,0.48,27.1),slate)
	g.box(art,Vector3(7.33,2.33,5.8),Vector3(0.062,0.29,27.0),jade)
	g.box(art,Vector3(7.32,3.20,5.8),Vector3(0.10,0.106,27.1),green)
	for i in range(8):
		var z:float=-7.0+i*3.7
		g.box(art,Vector3(7.39,1.5,z),Vector3(0.16,3.0,0.25),steel)
		g.box(art,Vector3(7.34,2.94,z+0.37),Vector3(0.15,0.14,0.66),ivory)
	# Flush platform bay markings make the roofless view legible.
	for n in range(3):
		var z:=14.05-8.15*float(n)
		g.box(art,Vector3(-5.35,0.004,z),Vector3(1.37,0.014,0.062),yellow)
		g.box(art,Vector3(-5.35,0.004,z-0.52),Vector3(1.37,0.014,0.062),yellow)
		g.box(art,Vector3(-6.03,0.004,z-0.26),Vector3(0.058,0.014,0.53),yellow)
		g.box(art,Vector3(-4.67,0.004,z-0.26),Vector3(0.058,0.014,0.53),yellow)
		g.box(art,Vector3(4.92,0.004,z+0.06),Vector3(2.85,0.014,0.07),jade)
		g.box(art,Vector3(4.92,0.004,z-0.54),Vector3(2.85,0.014,0.07),jade)
		var way:=Label3D.new()
		way.text="LINE 02"
		way.font_size=42
		way.outline_size=0
		way.pixel_size=0.0074
		way.modulate=Color("#bbd7bb")
		way.rotation.x=-PI*0.5
		way.position=Vector3(4.92,0.013,z-0.24)
		art.add_child(way)
	for z:float in [0.7,11.25]:
		_route_board(g,art,z,slate,shell,jade,yellow)
	for z:float in [-4.25,4.9,13.25]:
		var light:OmniLight3D=g.lamp(Vector3(5.76,2.72,z),Color("#f0f7d4"),1.12,8.2)
		light.shadow_enabled=false
	# Station terminus remains legible but doesn't occlude a player from behind.
	g.box(g,Vector3(0,1.32,-7.54),Vector3(14.68,2.64,0.44),green)
	g.box(art,Vector3(0,2.59,-7.31),Vector3(14.58,0.13,0.105),ivory)
	g.box(art,Vector3(0,2.06,-7.28),Vector3(5.08,0.70,0.12),slate)
	_label(art,"METRO STATION",Vector3(0,2.08,-7.20),0.0,0.012,55,Color("#f5f6df"))
	g.box(art,Vector3(-3.27,1.87,-7.26),Vector3(1.05,0.98,0.14),jade)
	_label(art,"M",Vector3(-3.27,1.88,-7.17),0.0,0.013,59,Color("#ffffff"))
	preload("res://levels/interior_metro_detail.gd").apply(art)

static func _carriage(g:Node3D, art:Node3D, z:float, shell:Material, steel:Material, green:Material, glass:Material, ivory:Material, route:Material, slate:Material)->void:
	g.box(g,Vector3(-8.55,1.45,z),Vector3(2.08,2.13,11.90),shell)
	g.box(art,Vector3(-8.55,0.24,z),Vector3(1.91,0.50,11.59),slate)
	g.box(art,Vector3(-8.55,2.54,z),Vector3(2.04,0.13,11.87),steel)
	g.box(art,Vector3(-7.49,0.95,z),Vector3(0.055,0.27,11.75),green)
	g.box(art,Vector3(-7.49,2.24,z),Vector3(0.048,0.07,11.74),ivory)
	for k in range(6):
		var cz:float=z+(k-2.5)*1.89
		if k==1 or k==4:
			g.box(art,Vector3(-7.48,1.41,cz),Vector3(0.038,1.55,1.23),steel)
			for offset:float in [-0.31,0.31]:
				g.box(art,Vector3(-7.447,1.75,cz+offset),Vector3(0.046,0.51,0.37),glass)
			g.box(art,Vector3(-7.446,1.39,cz),Vector3(0.023,1.48,0.034),slate)
			g.box(art,Vector3(-7.458,0.63,cz),Vector3(0.036,0.08,1.18),route)
		else:
			g.box(art,Vector3(-7.485,1.68,cz),Vector3(0.053,0.66,1.39),green)
			g.box(art,Vector3(-7.452,1.69,cz),Vector3(0.045,0.46,1.22),glass)
			g.box(art,Vector3(-7.425,1.73,cz+0.23),Vector3(0.010,0.093,0.24),steel)
	for end:float in [-1.,1.]:
		var cap_z:float=z+end*5.958
		g.box(art,Vector3(-8.55,1.66,cap_z),Vector3(1.51,0.77,0.07),green)
		g.box(art,Vector3(-8.55,1.75,cap_z+end*0.045),Vector3(1.31,0.48,0.055),glass)
		for x:float in [-9.18,-7.91]:
			g.box(art,Vector3(x,0.83,cap_z+end*0.054),Vector3(0.20,0.11,0.08),ivory)

static func _route_board(g:Node3D, art:Node3D, z:float, slate:Material, shell:Material, jade:Material, yellow:Material)->void:
	g.box(art,Vector3(7.31,1.71,z),Vector3(0.13,1.01,2.54),slate)
	g.box(art,Vector3(7.232,1.60,z),Vector3(0.08,0.59,2.35),shell)
	g.box(art,Vector3(7.18,1.61,z),Vector3(0.017,0.053,1.99),jade)
	for i in range(5):
		g.box(art,Vector3(7.167,1.61,z+(i-2)*0.45),Vector3(0.013,0.12,0.12),yellow)
	_label(art,"LINE 02  •  PLATFORM",Vector3(7.223,2.042,z),-PI*0.5,0.006,32,Color("#f1f6ce"))

static func _label(root:Node3D, words:String, pos:Vector3, angle:float, scale:float, size:int, tint:Color)->void:
	var lbl:=Label3D.new()
	lbl.text=words
	lbl.font_size=size
	lbl.outline_size=5
	lbl.pixel_size=scale
	lbl.modulate=tint
	lbl.position=pos
	lbl.rotation.y=angle
	root.add_child(lbl)

static func _batch(root:Node3D, points:Array[Vector3], size:Vector3, material:Material)->void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=material
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=points.size()
	for i in points.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
	var instances:=MultiMeshInstance3D.new()
	instances.multimesh=batch
	root.add_child(instances)
