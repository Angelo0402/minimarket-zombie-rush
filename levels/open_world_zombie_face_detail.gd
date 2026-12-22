extends RefCounted
## Repaint only the imported facial geometry. The original four-component skin
## weights/indices and mesh bind data remain on every replacement surface.
static var _cache: Dictionary = {}
static var _eyes: Array[StandardMaterial3D] = []

static func apply(src: Node, _slot: int, runner: bool) -> void:
	var meshes := src.find_children("*", "MeshInstance3D", true, false)
	if src is MeshInstance3D:
		meshes.append(src)
	for item in meshes:
		var mi := item as MeshInstance3D
		var original := mi.mesh as ArrayMesh
		if original == null or original.get_blend_shape_count() != 0:
			continue
		for i in original.get_surface_count():
			var mat := original.surface_get_material(i)
			if mat == null or mat.resource_name != "Face":
				continue
			if not _cache.has(original):
				var baked := _paint(original, i)
				_cache[original] = baked
				_cache[baked] = baked
			mi.mesh = _cache[original]
			if _eyes.is_empty():
				for hue in [Color("#bc8532"), Color("#dfab42")]:
					var m := StandardMaterial3D.new()
					m.vertex_color_use_as_albedo = true
					m.roughness = 0.92
					m.albedo_color = hue
					_eyes.append(m)
			mi.set_surface_override_material(i, _eyes[int(runner)])
			break

static func _paint(original: ArrayMesh, face: int) -> ArrayMesh:
	var result := ArrayMesh.new()
	var bounds := AABB()
	for i in original.get_surface_count():
		var arrays := original.surface_get_arrays(i)
		if i == face:
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if positions.is_empty():
				return original
			bounds = AABB(positions[0], Vector3.ZERO)
			for p in positions:
				bounds = bounds.expand(p)
			# Both source assets are authored Z-up in mesh-local coordinates.
			# Color follows the weighted vertices even when the head twists.
			var colors := PackedColorArray()
			for p in positions:
				var x := (p.x - bounds.get_center().x) / bounds.size.x
				var h := (p.z - bounds.position.z) / bounds.size.z
				var ridge := 0.74 + 0.23 * absf(x) + 0.025 * signf(x)
				var slit := (1.0 - smoothstep(0.03, 0.22, absf(h-ridge))) * (1.0 - smoothstep(0.32, 0.48, absf(x)))
				colors.append(Color(0.055, 0.052, 0.061).lerp(Color.WHITE, slit))
			arrays[Mesh.ARRAY_COLOR] = colors
		result.add_surface_from_arrays(original.surface_get_primitive_type(i), arrays, [], {}, original.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		result.surface_set_material(i, original.surface_get_material(i))
		result.surface_set_name(i, original.surface_get_name(i))
	return result
