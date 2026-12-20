extends RefCounted
## Original neon street staging, separate from gameplay geometry and HUD.
## Seats are empty anchors: only the caller may put a real profile on one.
static func build(root:Node3D)->Dictionary:
	var room:=Node3D.new()
	room.name="NeonStreetLobbyArt"
	root.add_child(room)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#11162b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#90a4c1")
	env.ambient_light_energy=.51
	env.fog_enabled=true
	env.fog_density=.028
	env.fog_light_color=Color("#273046")
	env.fog_sky_affect=0.0
	world.environment=env
	room.add_child(world)
	var camera:=Camera3D.new()
	camera.name="LobbyHeroCamera"
	camera.fov=46.0
	camera.position=Vector3(0,1.46,7.25)
	room.add_child(camera)
	camera.look_at(Vector3(0,1.05,-.10),Vector3.UP)
	camera.make_current()
	var walls:Array=[]
	var accents:Array=[]
	var plates:Array=[]
	var tiles:Array=[]
	var blue:=Color("#61a9bb")
	var faded_blue:=Color("#3a6378")
	var amber:=Color("#c98757")
	var brick:=Color("#303547")
	var asphalt:=Color("#222839")
	_put(walls,Vector3(0,-.145,-2.0),Vector3(20,.23,23),asphalt)
	_put(walls,Vector3(0,-.088,-3.60),Vector3(18,.12,1.92),Color("#394254"))
	for i in range(18):
		var x := -8.7+.99*float(i)
		for j in range(2):
			_put(tiles,Vector3(x,-.019,-3.16-.80*float(j)),Vector3(.965,.048,.769),brick.lightened(.024*float((i+j*4)%4)))
	for i in range(7):
		var x:=-9.3+3.1*float(i)
		var h:=4.0+.4*float(i%3)
		_put(walls,Vector3(x,h*.5,-6.1),Vector3(2.99,h,.89),brick.darkened(.09*float(i%3)))
		_put(walls,Vector3(x,h-.14,-5.59),Vector3(3.2,.23,.19),Color("#465168"))
		_put(walls,Vector3(x,.48,-5.61),Vector3(2.94,.26,.18),Color("#535263"))
		for y in [1.72,3.0]:
			_put(walls,Vector3(x,y,-5.62),Vector3(2.42,.73,.13),asphalt)
			for panel in range(4):
				var q := x-1.02+float(panel)*.66
				_put(walls,Vector3(q,y,-5.528),Vector3(.055,.70,.055),brick.lightened(.12))
				if (i+panel+int(y))%4==0:
					_put(accents,Vector3(q+.24,y+.04,-5.539),Vector3(.18,.16,.055),faded_blue if i<4 else amber)
		if i in [1,3,5]:
			var cap:Color=blue if i<4 else amber
			_put(walls,Vector3(x,2.49,-5.57),Vector3(2.66,.302,.21),asphalt)
			_put(accents,Vector3(x,2.59,-5.447),Vector3(2.2,.048,.038),cap)
			for bar in range(5):
				_put(accents,Vector3(x-.65+.32*float(bar),2.47,-5.44),Vector3(.16,.035,.041),cap.darkened(.21))
	# Closed service bay off-center with visible ribs and frame, no wordmarks.
	for i in range(10):
		_put(walls,Vector3(5.48,.19+.252*float(i),-5.15),Vector3(2.37,.21,.113),Color("#414752"))
	_put(accents,Vector3(6.73,1.37,-5.05),Vector3(.076,.11,.057),amber)
	# A distant broken roofline, not the combat map.
	for i in range(10):
		var x:=-16.5+3.77*float(i)
		var h:=5.3+1.15*float((i*7)%5)
		_put(walls,Vector3(x,h*.5,-10.4-float(i%3)),Vector3(3.59,h,2.4),Color("#222b43"))
		for j in range(3):
			if (i+j)%3==0:
				_put(accents,Vector3(x-.59+.49*float(j),h-.88,-9.18-float(i%3)),Vector3(.15,.25,.036),Color("#526370"))
	var seats: Array[Node3D]=[]
	for i in range(4):
		var x:=-2.64+1.76*float(i)
		var a:=Node3D.new()
		a.name="SeatAnchor%d"%(i+1)
		a.position=Vector3(x,.052,0.09 if i%3==0 else -.10)
		root.add_child(a)
		seats.append(a)
		_put(plates,a.position-Vector3.UP*.030,Vector3(1.17,.06,.84),Color("#2b4457") if i==0 else Color("#293445"))
		_put(plates,a.position-Vector3.UP*.013,Vector3(1.04,.047,.744),Color("#333f4c"))
		for side in [-1.0,1.0]:
			_put(accents,a.position+Vector3(side*.495,.019,0),Vector3(.064,.018,.25),blue if i==0 else faded_blue.darkened(.35))
	# Directional lanes are floor paint with rough colored glints, never text.
	for i in range(15):
		var z:=-3.7+.36*float(i)
		var x:=-3.6+.07*float(i%4)
		_put(tiles,Vector3(x,.002,z),Vector3(.04,.008,.254),faded_blue.darkened(.19))
		_put(tiles,Vector3(-x,.002,z+.13),Vector3(.036,.008,.24),amber.darkened(.34))
	var cube:=BoxMesh.new()
	var pad:=CylinderMesh.new()
	pad.radial_segments=10
	pad.rings=0
	_batch(room,"LobbyWallsAndPavement",walls,cube,false,.69)
	_batch(room,"LobbyWetTiles",tiles,cube,false,.42)
	_batch(room,"LobbyUnoccupiedSeatPads",plates,pad,false,.58)
	_batch(room,"LobbyPhysicalNeon",accents,cube,true,.60)
	_light(room,Vector3(-4.9,2.6,2.4),Color("#9ed4f2"),2.3,8.9)
	_light(room,Vector3(3.1,2.4,-2.15),Color("#ffb87f"),2.7,7.4)
	return {"preview":seats[0],"camera":camera,"seats":seats}

static func _light(room:Node3D,p:Vector3,color:Color,strength:float,reach:float)->void:
	var light:=OmniLight3D.new()
	light.position=p
	light.light_color=color
	light.light_energy=strength
	light.omni_range=reach
	light.shadow_enabled=false
	room.add_child(light)

static func _put(items:Array,p:Vector3,size:Vector3,tint:Color)->void:
	items.append([Transform3D(Basis.from_scale(size),p),tint])

static func _batch(room:Node3D,label:String,items:Array,shape:Mesh,lit:bool,roughness:float)->void:
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=roughness
	if lit: material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=shape
	mesh.instance_count=items.size()
	var bounds:=AABB()
	for i in items.size():
		var item:Array=items[i]
		var pose:Transform3D=item[0]
		mesh.set_instance_transform(i,pose)
		mesh.set_instance_color(i,item[1])
		var c:=pose*shape.get_aabb()
		bounds=c if i==0 else bounds.merge(c)
	mesh.custom_aabb=bounds
	var batch:=MultiMeshInstance3D.new()
	batch.name=label
	batch.multimesh=mesh
	batch.material_override=material
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(batch)
