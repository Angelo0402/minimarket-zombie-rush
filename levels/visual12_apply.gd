extends RefCounted
## Apply Muse 01-04 mobile materials to world meshes that still use StandardMaterial3D.
## Skips characters, signs already reserved for bloom, and existing shader overrides.
const MatShader := preload("res://levels/distrito_materials.gdshader")
const Distrito := preload("res://levels/distrito_v3.gd")

static func apply(root: Node) -> int:
	var profile := Distrito.gfx_profile()
	var quality := 0.0 if profile == "performance" else (2.0 if profile == "quality" else 1.0)
	var applied := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		if _skip(mesh):
			continue
		for s in mesh.mesh.get_surface_count():
			if mesh.get_surface_override_material(s) is ShaderMaterial:
				continue
			var src: Material = mesh.get_active_material(s)
			if not (src is StandardMaterial3D):
				continue
			var base := src as StandardMaterial3D
			# distrito_materials has no albedo texture input. Replacing a
			# textured material (Pack3 cars a5eeae5) kept only white
			# albedo_color and turned the good cars into white ghosts.
			if base.albedo_texture != null:
				continue
			var mat := ShaderMaterial.new()
			mat.shader = MatShader
			mat.set_shader_parameter("base_color", base.albedo_color)
			mat.set_shader_parameter("roughness_base", base.roughness)
			mat.set_shader_parameter("metallic_base", base.metallic)
			mat.set_shader_parameter("quality", quality)
			mat.set_shader_parameter("normal_strength", 0.0 if quality <= 0.0 else 0.32)
			mat.set_shader_parameter("ao_strength", 0.16 if quality <= 0.0 else 0.32)
			if base.emission_enabled:
				mat.set_shader_parameter("emission_color", base.emission)
				mat.set_shader_parameter("emission_energy", base.emission_energy_multiplier)
			mesh.set_surface_override_material(s, mat)
			applied += 1
	return applied

static func _skip(mesh: MeshInstance3D) -> bool:
	var cursor: Node = mesh
	while cursor:
		var label := String(cursor.name)
		if label.contains("Operator") or label.contains("Walker") or label.contains("Character") or label.contains("AtmosphereFx") or label.contains("Hud") or label.begins_with("ExpandCar"):
			return true
		cursor = cursor.get_parent()
	var n := String(mesh.name).to_lower()
	return n.contains("sign") or n.contains("neon") or n.contains("water") or n.contains("wet") or n.contains("caustic") or n.contains("canal")
