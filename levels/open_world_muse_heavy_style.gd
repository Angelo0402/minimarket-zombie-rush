extends RefCounted
## Per-instance clothing and skin palette for ordinary heavies. No chest overlay.
static var _finishes: Dictionary = {}

static func apply(_src: Node3D, _rig: Skeleton3D, mesh: MeshInstance3D, slot: int) -> bool:
	var variant := posmod(slot,2)
	for i in mesh.mesh.get_surface_count():
		var source := mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if not source: continue
		var key := String(source.resource_name).to_lower()
		var tone := Color.TRANSPARENT
		if key.ends_with("_vest") or key.ends_with("_apron"): tone = Color("#554639") if variant else Color("#34485a")
		elif key.ends_with("_shirt") or key.ends_with("_sweater"): tone = Color("#293439")
		elif key.ends_with("_pack") or key.ends_with("_cap"): tone = Color("#755143")
		elif key.ends_with("_scarf") or key.ends_with("_paper") or key.ends_with("_ice"): tone = Color("#bf9460")
		elif key.ends_with("_skin"): tone = Color("#aca27d")
		elif key.ends_with("_skin_dark"): tone = Color("#6b695a")
		if tone.a == 0: continue
		var mk := "%d/%s" % [source.get_instance_id(),tone.to_html()]
		if not _finishes.has(mk):
			var finish := source.duplicate() as StandardMaterial3D
			finish.albedo_color = tone
			if key.ends_with("_skin"):
				finish.emission_enabled = true
				finish.emission = tone
				finish.emission_energy_multiplier = .055
			_finishes[mk] = finish
		mesh.set_surface_override_material(i,_finishes[mk])
	return true
