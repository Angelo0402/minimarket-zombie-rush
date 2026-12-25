extends RefCounted
## Uses the native lit material's grazing-angle response, not a second pass.
## Call on equip (after readability), or when changing the graphics profile.
const STATE := &"dot_fresnel_overrides"
const STRENGTH := {"balanced": 0.08, "quality": 0.12}
static var variants: Dictionary = {}

static func apply(actor: Node3D, profile: String) -> int:
	if not is_instance_valid(actor) or not actor.has_meta(&"walker_mesh"):
		return 0
	var mesh := actor.get_meta(&"walker_mesh") as MeshInstance3D
	if not is_instance_valid(mesh) or not mesh.mesh:
		return 0
	var state: Dictionary = mesh.get_meta(STATE, {})
	var count := 0
	for i in mesh.mesh.get_surface_count():
		var previous := mesh.get_surface_override_material(i)
		if state.has(i):
			var entry: Array = state[i]
			if previous != entry[1]:
				# Another effect took ownership. Never overwrite it.
				state.erase(i)
				continue
			previous = entry[0] as Material
		var source := previous if previous != null else mesh.mesh.surface_get_material(i)
		var standard := source as StandardMaterial3D
		if not STRENGTH.has(profile) or mesh.material_override != null or standard == null or standard.rim_enabled or standard.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			if state.erase(i):
				mesh.set_surface_override_material(i, previous)
			continue
		var by_profile: Dictionary = variants.get(standard, {})
		var styled := by_profile.get(profile) as StandardMaterial3D
		if styled == null:
			styled = standard.duplicate(false) as StandardMaterial3D
			styled.next_pass = standard.next_pass
			styled.rim_enabled = true
			styled.rim = STRENGTH[profile]
			styled.rim_tint = 0.65
			by_profile[profile] = styled
			variants[standard] = by_profile
		if mesh.get_surface_override_material(i) != styled:
			mesh.set_surface_override_material(i, styled)
		state[i] = [previous, styled]
		count += 1
	if not state.is_empty():
		mesh.set_meta(STATE, state)
	elif mesh.has_meta(STATE):
		mesh.remove_meta(STATE)
	return count
