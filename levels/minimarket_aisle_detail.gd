extends RefCounted
const Palette = preload("res://art/materials/night_palette.gd")
## Night minimarket production dressing. All locations sit inside cooler or
## shelf footprints; the flat floor wear doesn't participate in collision.
static func build(game:Node3D)->void:
	if game.has_node("MinimarketAisleDetail"):
		return
	var root:=Node3D.new()
	root.name="MinimarketAisleDetail"
	game.add_child(root)
	var satin:Array=[]
	var paper:Array=[]
	var wires:Array=[]
	var ice:=Palette.COLD_HIGHLIGHT
	var steel:=Palette.PAINTED_STEEL
	var ink:=Palette.RECESS
	var whisper:=Palette.PAPER_CREAM
	var ochre:=Palette.PAPER_OCHRE
	var gold:=Palette.SAFETY_AMBER
	var red:=Palette.SAFETY_RED
	var tape:=Palette.MUTED_TEAL
	for bay in range(6):
		var z:=5.2-float(bay)*1.95
		# Clips/stickers are affixed to jamb, not hovering in front of stock.
		for row in range(4):
			var y:=0.61+float(row)*.445
			for slot in range(3):
				var zz:=z-.455+float(slot)*.44
				_piece(satin,Vector3(-4.947,y+.004,zz),Vector3(.022,.078,.159),ink)
				_piece(paper,Vector3(-4.933,y+.011,zz),Vector3(.011,.051,.137),ochre if (bay+row+slot)%5==0 else whisper)
				for bar in range(3):
					_piece(paper,Vector3(-4.926,y+.011,zz-.042+float(bar)*.026),Vector3(.006,.021,.013 if bar%2==0 else .007),ink)
		# Small fixed frame wear, exposed fasteners and a worn compressor label.
		for i in range(4):
			var zz:=z-.48+float(i)*.32
			_piece(satin,Vector3(-4.952,.314,zz),Vector3(.021,.069,.111),steel)
			_piece(satin,Vector3(-4.939,.313,zz+.01),Vector3(.009,.019,.018),ice)
		_piece(paper,Vector3(-4.972,1.24,z-.738),Vector3(.013,.124,.087),tape if bay%2==0 else red)
		_piece(paper,Vector3(-4.961,1.252,z-.739),Vector3(.009,.016,.061),whisper)
		_piece(paper,Vector3(-4.962,1.22,z-.737),Vector3(.008,.011,.045),steel)
		# Thin reflection fragments sit on the pane plane, never cover the whole door.
		for flake in range(4):
			var yy:=1.53+.128*float(flake)
			var zz:=z+.09+.127*float(flake)
			var tint:=Palette.REFLECTION_LOW.lerp(Palette.REFLECTION_HIGH,.20*float((bay+flake)%3))
			_piece(wires,Vector3(-4.961,yy,zz),Vector3(.009,.10,.009+.003*(flake%2)),tint,-.42,Vector3.RIGHT)
		# Maintenance chips and drips tight to existing toe kick, out of travel routes.
		for f in range(3):
			var sx:=-4.83+.052*float((f+bay)%3)
			var sz:=z-.4+.31*float(f)
			_piece(satin,Vector3(sx,.006,sz),Vector3(.075+.026*float(f),.005,.17),Color("#384451"),.20*float(f-1),Vector3.UP)
	# Three low-key ads using original pixel emblems, not broad emissive sheets.
	for panel in range(3):
		var z:=4.64-3.91*float(panel)
		_piece(satin,Vector3(-5.096,2.756,z),Vector3(.104,.257,1.245),steel)
		_piece(paper,Vector3(-5.038,2.756,z),Vector3(.015,.217,1.183),ink)
		_mark(paper,z-.375,2.752,panel)
		var hue:=gold if panel==0 else Color("#638d91") if panel==1 else Color("#926376")
		_piece(paper,Vector3(-5.025,2.791,z+.14),Vector3(.012,.044,.43),hue)
		_piece(paper,Vector3(-5.024,2.739,z+.11),Vector3(.012,.021,.35),whisper)
		_piece(paper,Vector3(-5.024,2.711,z+.018),Vector3(.012,.018,.157),hue)
	# Paper shelf dividers and safety stripe accents on existing right endcaps.
	for rack in range(1,4):
		var z:=4.8-float(rack)*3.7+1.68-.03
		for tier in range(4):
			var y:=.23+float(tier)*.53
			var tone:=whisper if (rack+tier)%3==0 else ochre
			_piece(paper,Vector3(4.88,y+.016,z),Vector3(.16,.039,.015),tone)
			_piece(paper,Vector3(5.43,y+.015,z),Vector3(.13,.038,.015),tone)
			_piece(paper,Vector3(4.862,y+.018,z+.009),Vector3(.059,.011,.005),ink)
		_piece(satin,Vector3(4.77,.112,z+.009),Vector3(.227,.105,.014),steel)
		for i in range(4):
			_piece(paper,Vector3(4.69+float(i)*.056,.11,z+.019),Vector3(.027,.074,.009),gold,.44)
	var box:=BoxMesh.new()
	_batch(root,"AisleHardwareAndWear",box,satin,Palette.PAINTED_HARDWARE)
	_batch(root,"AisleTicketsAndArt",box,paper,Palette.PRINTED_PAPER)
	_batch(root,"AisleGlassReflectionFragments",box,wires,Palette.GLASS_REFLECTION_ACCENT)

static func _mark(items:Array,z:float,y:float,kind:int)->void:
	var pattern:=["0011100","0111110","1111111","0011100","0001000"] if kind==0 else ["0011000","0111101","1111111","0111101","0011000"] if kind==1 else ["0100010","1110111","1111111","0111110","0011100"]
	var tint:=Color("#cbad76") if kind==0 else Color("#81ada9") if kind==1 else Color("#c1909d")
	for row in pattern.size():
		for col in 7:
			if pattern[row][col]=="1":
				_piece(items,Vector3(-5.023,y+(2.0-float(row))*.030,z+(float(col)-3.0)*.031),Vector3(.012,.024,.025),tint)

static func _piece(items:Array,p:Vector3,size:Vector3,tint:Color,angle:=0.0,axis:=Vector3.BACK)->void:
	items.append([Transform3D(Basis(axis,angle)*Basis.from_scale(size),p),tint])

static func _batch(root:Node3D,label:String,shape:Mesh,items:Array,surface:Vector2)->void:
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.metallic=surface.x
	material.roughness=surface.y
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=shape
	mesh.instance_count=items.size()
	var bounds:=AABB()
	for i in items.size():
		var cell:Array=items[i]
		var pose:Transform3D=cell[0]
		mesh.set_instance_transform(i,pose)
		mesh.set_instance_color(i,cell[1])
		var c:=pose*shape.get_aabb()
		bounds=c if i==0 else bounds.merge(c)
	mesh.custom_aabb=bounds
	var view:=MultiMeshInstance3D.new()
	view.name=label
	view.multimesh=mesh
	view.material_override=material
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(view)
