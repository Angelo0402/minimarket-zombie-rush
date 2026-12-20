extends RefCounted
## A cosmetic batch only. Add trim flat to a walked floor, or mount it inside
## the envelope of a known fixture. Do not call g.box(g, ...) to dress a room.

static func add(items:Array,p:Vector3,s:Vector3,color:Color)->void:
	items.append([Transform3D(Basis.from_scale(s),p),color])

static func finish(root:Node3D,items:Array,name:String,emission:=false)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=BoxMesh.new()
	mm.instance_count=items.size()
	for i in range(items.size()):
		mm.set_instance_transform(i,items[i][0])
		mm.set_instance_color(i,items[i][1])
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=0.79
	if emission:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var n:=MultiMeshInstance3D.new()
	n.name=name
	n.multimesh=mm
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)

static func caption(root:Node3D,p:Vector3,dir:float,words:String,scale:float,c:Color)->void:
	var b:=Label3D.new()
	b.text=words
	b.font_size=42
	b.outline_size=0
	b.pixel_size=scale
	b.modulate=c
	b.position=p
	b.rotation_degrees.y=dir
	b.shaded=false
	root.add_child(b)
