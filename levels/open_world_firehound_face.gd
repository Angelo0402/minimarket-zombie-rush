extends RefCounted
## Original ash-hound face, two cached draw surfaces per pivot. +Z forward.
static var cache:Dictionary={}

static func apply(dog:Node3D)->void:
	var head:=dog.get_node("Chest/Head") as Node3D
	var jaw:=head.get_node("Jaw") as Node3D
	if head.has_node("AshMask"): return
	for pivot in [head,jaw]:
		for old in pivot.get_children():
			if old is MeshInstance3D: old.hide()
		var lower:bool=pivot==jaw
		var part:=MeshInstance3D.new()
		part.name="AshMandible" if lower else "AshMask"
		if not cache.has(lower): cache[lower]=_build(lower)
		part.mesh=cache[lower]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(part)

static func _build(lower:bool)->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.77
	s.set_material(m)
	if lower:
		_spur(s,Vector3(0,-.043,.115),Vector3(.104,.059,.13),Vector3(0,-.065,.34),Color("#4b2928"))
	else:
		_spur(s,Vector3(0,-.01,.48),Vector3(.071,.049,.028),Vector3(0,-.017,.535),Color("#221b1a"))
	for k in [-1.,1.]:
		var x:=float(k)
		if not lower:
			_spur(s,Vector3(x*.105,.115,.09),Vector3(.065,.055,.074),Vector3(x*.18,.225,-.145),Color("#493738"))
			_spur(s,Vector3(x*.115,.105,.205),Vector3(.062,.045,.076),Vector3(x*.089,.071,.33),Color("#463931"))
			_spur(s,Vector3(x*.14,.063,.237),Vector3(.023,.018,.043),Vector3(x*.114,.059,.312),Color("#ffb32e"))
		for j in 4:
			var z:=.224+.059*j
			if lower: z-=.16
			var y:=-.014 if lower else -.071
			var base:=Vector3(x*(.102-.006*j),y,z)
			_spur(s,base,Vector3(.016,.018,.023),base+Vector3(-x*.008,(.047 if lower else -.09)*(.63 if j!=2 else 1.),-.013),Color("#d4be93"))
	s.generate_normals()
	var result:=s.commit()
	if not lower:
		var glow:=StandardMaterial3D.new()
		glow.albedo_color=Color("#ffb637")
		glow.emission_enabled=true
		glow.emission=Color("#ff8c23")
		glow.emission_energy_multiplier=1.8
		glow.cull_mode=BaseMaterial3D.CULL_DISABLED
		var e:=SurfaceTool.new()
		e.begin(Mesh.PRIMITIVE_TRIANGLES)
		e.set_material(glow)
		for k in [-1.,1.]:
			var x:=float(k)
			for p in [Vector3(x*.16,.068,.219),Vector3(x*.153,.083,.26),Vector3(x*.119,.064,.316)]: e.add_vertex(p)
		e.generate_normals()
		e.commit(result)
	return result

static func _spur(s:SurfaceTool,c:Vector3,r:Vector3,tip:Vector3,col:Color)->void:
	var axis:=(tip-c).normalized()
	var a:=axis.cross(Vector3.RIGHT).normalized()
	var b:=axis.cross(a).normalized()
	for i in 6:
		var v:=c+(a*cos(i*TAU/6.)+b*sin(i*TAU/6.))*r
		var w:=c+(a*cos((i+1)*TAU/6.)+b*sin((i+1)*TAU/6.))*r
		for p in [w,v,tip,c,v,w]:
			s.set_color(col.lightened(.045*float(i%3)))
			s.add_vertex(p)
