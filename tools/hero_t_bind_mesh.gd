extends RefCounted
## Offline authoring helper. Input shell vertices are in the original skeleton's space.
## Returned node must be parented directly under target. Source assets are never edited.
static func build(original: Skeleton3D, shell: MeshInstance3D, target: Skeleton3D) -> MeshInstance3D:
	if original == null or shell == null or target == null or shell.skin == null or not shell.mesh is ArrayMesh:
		return null
	var source := shell.mesh as ArrayMesh
	var skin := Skin.new()
	var offsets: Array[Transform3D] = []
	for i in range(shell.skin.get_bind_count()):
		var bone := shell.skin.get_bind_bone(i)
		var bind_name := shell.skin.get_bind_name(i)
		if bind_name != &"":
			bone = original.find_bone(bind_name)
		if bone < 0 or bone >= original.get_bone_count():
			return null
		var dest := target.find_bone(original.get_bone_name(bone))
		if dest < 0:
			return null
		var rest := target.get_bone_global_rest(dest)
		offsets.append(rest * shell.skin.get_bind_pose(i))
		skin.add_bind(dest, rest.affine_inverse())
	var mesh := ArrayMesh.new()
	for s in range(source.get_surface_count()):
		var a := source.surface_get_arrays(s).duplicate(true)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var flags := source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var stride := 8 if flags != 0 else 4
		if b.size() != stride * v.size() or w.size() != b.size() or n.size() != v.size():
			return null
		for j in range(v.size()):
			var p := Vector3.ZERO
			var blend := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
			var total := 0.0
			for k in range(j * stride, (j + 1) * stride):
				if w[k] == 0.0:
					continue
				if b[k] < 0 or b[k] >= offsets.size():
					return null
				var t := offsets[b[k]]
				p += (t * v[j]) * w[k]
				blend.x += t.basis.x * w[k]
				blend.y += t.basis.y * w[k]
				blend.z += t.basis.z * w[k]
				total += w[k]
			if total <= 0.0 or absf(blend.determinant()) < 0.000001:
				return null
			v[j] = p / total
			n[j] = (blend.inverse().transposed() * n[j]).normalized()
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), a, [], {}, flags)
		mesh.surface_set_material(s, shell.get_active_material(s))
		mesh.surface_set_name(s, source.surface_get_name(s))
	var out := MeshInstance3D.new()
	out.name = shell.name
	out.mesh = mesh
	out.skin = skin
	out.skeleton = NodePath("..")
	return out
