extends RefCounted
## Only batch identical skin layouts and coincident mesh coordinate spaces.
static var cache:Dictionary={}
static func combine(src:Node3D,rig:Skeleton3D)->MeshInstance3D:
	var parts:=src.find_children("*","MeshInstance3D",true,false)
	if parts.is_empty():return null
	var first:=parts[0] as MeshInstance3D
	if not first.skin:return null
	var groups:Dictionary={}
	for m:MeshInstance3D in parts:
		if m.skin!=first.skin or m.get_node_or_null(m.skeleton)!=rig or not m.global_transform.is_equal_approx(first.global_transform):return null
		if not m.mesh is ArrayMesh or m.mesh.get_blend_shape_count()!=0:return null
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:return null
			var mat:=m.get_active_material(i)
			if not groups.has(mat):groups[mat]=[]
			groups[mat].append([m.mesh,i])
	var merged:ArrayMesh=cache.get(first.mesh)
	if not merged:
		merged=ArrayMesh.new()
		for mat in groups:
			var st:=SurfaceTool.new()
			for part in groups[mat]:st.append_from(part[0],part[1],Transform3D.IDENTITY)
			st.set_material(mat)
			st.commit(merged)
		cache[first.mesh]=merged
	var out:=MeshInstance3D.new()
	rig.add_child(out)
	out.global_transform=first.global_transform
	out.mesh=merged
	out.skin=first.skin
	out.skeleton=NodePath("..")
	for m in parts:m.hide()
	return out
