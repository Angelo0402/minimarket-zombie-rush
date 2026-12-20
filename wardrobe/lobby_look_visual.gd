extends RefCounted
## Same cosmetic application for the isolated lobby rig and the live D1 rig.
## Only our own meshes/materials are touched; bones and held items are untouched.
const PALETTES:=["#45576d","#41908b","#ab6958","#8c8496","#b5a77d"]
const SLOTS:=["Spine","Arm_L","Arm_R","Foot_L","Foot_R"]
const MOUNTS:=["Spine","Head"]
static var _accent_meshes:Dictionary={}
static var _cloth:BoxMesh
static var _curve:SphereMesh

static func apply(actor:Node3D,index:int,preset:int)->bool:
	var rig:=actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig==null or index<0 or index>=4 or preset<0 or preset>=PALETTES.size():
		return false
	for slot:String in SLOTS:
		if rig.get_node_or_null("Visual_"+slot+"/Courier_"+slot)==null:
			return false
	if rig.get_node_or_null("Visual_Head/Courier_Head")==null:
		return false
	var tint:=Color(PALETTES[preset])
	for i in range(4):
		for slot:String in MOUNTS:
			var n:=_accent(rig,i,slot)
			n.visible=i==index
			(n.material_override as StandardMaterial3D).albedo_color=Color.WHITE.lerp(tint,.28)
	for slot:String in SLOTS:
		var item:=rig.get_node("Visual_"+slot+"/Courier_"+slot) as MeshInstance3D
		var material:=item.material_override as StandardMaterial3D
		if material==null:
			material=StandardMaterial3D.new()
			material.vertex_color_use_as_albedo=true
			material.roughness=0.82
			item.material_override=material
		material.albedo_color=Color.WHITE.lerp(tint,0.55 if slot.begins_with("Foot") else 0.45)
	actor.set_meta(&"lobby_variant_index",index)
	return true

static func set_visible(actor:Node3D,enabled:bool)->void:
	if not actor.has_meta(&"lobby_variant_index"):
		return
	var rig:=actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig==null:
		return
	for i in range(4):
		for slot:String in MOUNTS:
			var n:=rig.get_node_or_null("Visual_"+slot+"/LobbyLookAccent%d"%i) as MeshInstance3D
			if n!=null:
				n.visible=enabled and i==int(actor.get_meta(&"lobby_variant_index"))

static func _accent(rig:Skeleton3D,index:int,slot:String)->MeshInstance3D:
	var holder:=rig.get_node("Visual_"+slot) as Node3D
	var tag:="LobbyLookAccent%d"%index
	var n:=holder.get_node_or_null(tag) as MeshInstance3D
	if n!=null:
		return n
	var key:=str(index)+slot
	if not _accent_meshes.has(key):
		_accent_meshes[key]=_build(index,slot)
	n=MeshInstance3D.new()
	n.name=tag
	n.mesh=_accent_meshes[key]
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.83
	n.material_override=material
	holder.add_child(n)
	return n

static func _build(i:int,slot:String)->ArrayMesh:
	if _cloth==null:
		_cloth=BoxMesh.new()
		_curve=SphereMesh.new()
		_curve.radial_segments=8
		_curve.rings=4
	var b:=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	if slot=="Head":
		match i:
			0: # Courier: thin worn canvas headband, asymmetric patch.
				_part(b,Vector3(-.013,.296,.002),Vector3(.470,.065,.410),"#655447",true,-.13)
				_part(b,Vector3(-.132,.284,-.203),Vector3(.086,.044,.029),"#b38365",false,-.13)
			1: # Mechanic: folded rollcap and faint grease mark.
				_part(b,Vector3(.007,.348,.017),Vector3(.452,.174,.368),"#998b6e",true,.09)
				_part(b,Vector3(.074,.320,-.151),Vector3(.28,.073,.185),"#696358",true,.13)
				_part(b,Vector3(.152,.105,-.172),Vector3(.041,.049,.025),"#7b5850",true,.17)
			2: # Outrider: knit ear warmer behind visible hair.
				_part(b,Vector3(.016,.217,.064),Vector3(.482,.091,.358),"#464955",true,.06)
				_part(b,Vector3(.231,.174,.016),Vector3(.062,.113,.099),"#646779",true,.10)
			3: # Medic: small narrow frames, eyes and mouth stay visible.
				for side in [-1.0,1.0]:
					_part(b,Vector3(side*.087,.173,-.222),Vector3(.103,.022,.020),"#5b494d",true)
					_part(b,Vector3(side*.124,.160,-.215),Vector3(.023,.041,.025),"#77666a",true)
				_part(b,Vector3(0,.168,-.229),Vector3(.048,.016,.015),"#5b494d",true)
	else:
		match i:
			0: # Wrapped scarf, with one tail against the jacket.
				_part(b,Vector3(.015,1.111,-.110),Vector3(.362,.117,.319),"#8d6353",true,.12)
				_part(b,Vector3(-.075,1.025,-.197),Vector3(.107,.244,.075),"#9d735c",true,-.29)
				_part(b,Vector3(-.11,.955,-.208),Vector3(.083,.076,.058),"#654f54",true,-.19)
			1: # Reflective service-jacket yoke and asymmetrical patch pocket.
				for z in [-.198,.194]:
					_part(b,Vector3(.014,1.037,z),Vector3(.340,.060,.043),"#a6af91",true,.05)
				_part(b,Vector3(.133,.878,-.200),Vector3(.145,.172,.055),"#4f615d",true,.05)
				_part(b,Vector3(.132,.924,-.229),Vector3(.129,.025,.020),"#b6ac80",false,.04)
			2: # Slanted webbing, document pouch, stitched flap.
				_part(b,Vector3(-.038,.980,-.198),Vector3(.092,.355,.068),"#5f606b",true,-.69)
				_part(b,Vector3(-.166,.837,-.202),Vector3(.202,.175,.094),"#988466",true,-.21)
				_part(b,Vector3(-.161,.886,-.246),Vector3(.158,.062,.023),"#b19b76",true,-.22)
				_part(b,Vector3(-.163,.841,-.254),Vector3(.065,.033,.009),"#575359",false,-.22)
			3: # Layered medical overshirt and dark radio clip, no branded text.
				_part(b,Vector3(.090,.914,-.190),Vector3(.251,.359,.073),"#7b626b",true,.15)
				_part(b,Vector3(.119,.804,-.231),Vector3(.174,.114,.050),"#9b817e",true,.19)
				_part(b,Vector3(-.135,1.032,-.175),Vector3(.106,.195,.071),"#4b505b",true,-.23)
				_part(b,Vector3(-.132,1.114,-.198),Vector3(.092,.040,.037),"#aca191",true,-.20)
	return b.commit()

static func _part(tool:SurfaceTool,pos:Vector3,dims:Vector3,hex:String,rounded:bool,roll:=0.0)->void:
	var shape:Mesh=_curve if rounded else _cloth
	var data:=shape.surface_get_arrays(0)
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var orientation:=Basis(Vector3.BACK,roll)
	var tone:=Color(hex)
	for i in (indices.size() if not indices.is_empty() else verts.size()):
		var k:=indices[i] if not indices.is_empty() else i
		tool.set_color(tone)
		tool.set_normal((orientation*(normals[k]/dims)).normalized())
		tool.add_vertex(pos+orientation*(verts[k]*dims))
