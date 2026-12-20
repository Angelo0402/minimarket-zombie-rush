extends RefCounted
## Original courier-victim variation on the adopted CC0 walker rig.
## Per-instance surface overrides, plus one original animated Head attachment.
static var prop_mesh: ArrayMesh
static var cloth_materials: Dictionary={}

static func install(source:Node3D)->bool:
	var rigs:=source.find_children("*","Skeleton3D",true,false)
	var displays:=source.find_children("*","MeshInstance3D",true,false)
	if rigs.size()!=1 or displays.is_empty():
		return false
	var rig:=rigs[0] as Skeleton3D
	var display:=displays[0] as MeshInstance3D
	var head:=rig.find_bone("Head")
	if display.mesh==null or head<0:
		return false
	if rig.has_node("RunnerCourierHead"):
		return true
	var changed:=0
	for i in display.mesh.get_surface_count():
		var base:=display.mesh.surface_get_material(i) as StandardMaterial3D
		if base==null:
			continue
		var tint:=Color.TRANSPARENT
		var label:=base.resource_name
		match label:
			"Clothes": tint=Color("#a76554")
			"DarkClothes": tint=Color("#525c6b")
			"Pants": tint=Color("#374453")
		if tint.a<=0.0:
			continue
		var key:=label+":"+str(base.get_instance_id())
		if not cloth_materials.has(key):
			var dyed:=base.duplicate() as StandardMaterial3D
			dyed.resource_name="RunnerCourier"+label
			dyed.albedo_color=tint
			cloth_materials[key]=dyed
		display.set_surface_override_material(i,cloth_materials[key])
		changed+=1
	if changed==0:
		return false
	var joint:=BoneAttachment3D.new()
	joint.name="RunnerCourierHead"
	joint.bone_idx=head
	rig.add_child(joint)
	var prop:=MeshInstance3D.new()
	prop.name="TornScarfAndAsymmetricFace"
	if prop_mesh==null:
		prop_mesh=_mesh()
	prop.mesh=prop_mesh
	prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joint.add_child(prop)
	return true

static func _mesh()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A small dark enamel eyelid and torn cheek mask, in the imported Head
	# rig's measured local coordinate scale. Not centred mirrored face art.
	_patch(st,[
		Vector3(-.00287,.00499,.00467),Vector3(-.00231,.00447,.00504),
		Vector3(-.00154,.00440,.00510),Vector3(-.00190,.00381,.00493),
		Vector3(-.00257,.00358,.00439),Vector3(-.00294,.00388,.00419)
	],Color("#573c3c"))
	_patch(st,[
		Vector3(.00084,.00589,.00498),Vector3(.00233,.00605,.00496),
		Vector3(.00250,.00579,.00500),Vector3(.00198,.00555,.00519),
		Vector3(.00114,.00561,.00518)
	],Color("#59423e"))
	_patch(st,[
		Vector3(-.00289,.00338,.00407),Vector3(-.00148,.00370,.00474),
		Vector3(.00030,.00320,.00448),Vector3(.00101,.00248,.00386),
		Vector3(-.00123,.00169,.00397),Vector3(-.00289,.00215,.00306)
	],Color("#435260"))
	_patch(st,[
		Vector3(-.00292,.00234,.00325),Vector3(-.00126,.00227,.00405),
		Vector3(-.00175,.00162,.00389),Vector3(-.00268,.00077,.00273)
	],Color("#ad8d71"))
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.87
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

static func _patch(st:SurfaceTool,points:Array[Vector3],tint:Color)->void:
	var average:=Vector3.ZERO
	for p in points:
		average+=p
	average/=float(points.size())
	average.z+=.00018
	for i in points.size():
		var a:=points[i]
		var b:=points[(i+1)%points.size()]
		var n:=(a-average).cross(b-average).normalized()
		if n.z<0.0:
			n=-n
		for vertex in [average,a,b]:
			st.set_color(tint)
			st.set_normal(n)
			st.add_vertex(vertex)
