extends RefCounted
## Original depot rain uniform on the adopted CC0 male skeleton.
## No source GLB changes; only per-instance material overrides and head props.
static var _props: ArrayMesh
static var _outfit_materials: Dictionary = {}

static func install(source:Node3D)->bool:
	var rigs:=source.find_children("*","Skeleton3D",true,false)
	var meshes:=source.find_children("*","MeshInstance3D",true,false)
	if rigs.size()!=1 or meshes.is_empty():
		return false
	var rig:=rigs[0] as Skeleton3D
	var mesh:=meshes[0] as MeshInstance3D
	var head:=rig.find_bone("Head")
	if head<0 or mesh.mesh==null:
		return false
	if rig.has_node("DepotRainCap"):
		return true
	var changed:=0
	for i in mesh.mesh.get_surface_count():
		var base:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if base==null:
			continue
		var slot:=base.resource_name
		var tint:=Color.TRANSPARENT
		match slot:
			"Clothes": tint=Color("#866a3e")
			"DarkClothes": tint=Color("#4a5646")
			"Pants": tint=Color("#454958")
		if tint.a==0.0:
			continue
		var cache_key:=slot+":"+str(base.get_instance_id())
		if not _outfit_materials.has(cache_key):
			var derived:=base.duplicate() as StandardMaterial3D
			derived.albedo_color=tint
			derived.resource_name="Depot"+slot
			_outfit_materials[cache_key]=derived
		mesh.set_surface_override_material(i,_outfit_materials[cache_key])
		changed+=1
	if changed<2:
		return false
	var mount:=BoneAttachment3D.new()
	mount.name="DepotRainCap"
	mount.bone_idx=head
	rig.add_child(mount)
	var face:=MeshInstance3D.new()
	face.name="AngledOilskinAndTornJawWrap"
	if _props==null:
		_props=_build_props()
	face.mesh=_props
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(face)
	return true

static func _build_props()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Local X horizontal, Y up, Z towards the face of this adopted rig.
	_shape(s,Vector3(.00020,.00832,.00004),Vector3(.00445,.00122,.00334),Color("#7f6942"),-.10)
	_shape(s,Vector3(-.00019,.00759,.00255),Vector3(.00466,.00028,.00296),Color("#554936"),-.17)
	_shape(s,Vector3(-.00233,.00887,.00125),Vector3(.00051,.00044,.00131),Color("#9b8155"),-.17)
	_shape(s,Vector3(.00165,.00431,.00403),Vector3(.00107,.00063,.00051),Color("#6a6660"),.47)
	_shape(s,Vector3(.00222,.00364,.00341),Vector3(.00048,.00035,.00049),Color("#3d3839"),-.33)
	_shape(s,Vector3(-.00281,.00520,.00452),Vector3(.00020,.00064,.00025),Color("#743e3a"),.47)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.84
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	s.set_material(mat)
	return s.commit()

static func _shape(s:SurfaceTool,center:Vector3,half:Vector3,tint:Color,angle:float)->void:
	var bank:=Basis(Vector3.BACK,angle)
	var tips:Array[Vector3]=[Vector3.UP,Vector3.DOWN]
	for cap in range(2):
		for k in range(10):
			var a:=float(k)*TAU/10.0
			var b:=float(k+1)*TAU/10.0
			var p:=bank*(tips[cap]*half)
			var q:=bank*(Vector3(cos(a),0,sin(a))*half)
			var r:=bank*(Vector3(cos(b),0,sin(b))*half)
			var n:=(q-p).cross(r-p).normalized()
			if n.dot(p+q+r)<0:
				n=-n
			for t in [p,q,r]:
				s.set_normal(n)
				s.set_color(tint)
				s.add_vertex(center+t)
