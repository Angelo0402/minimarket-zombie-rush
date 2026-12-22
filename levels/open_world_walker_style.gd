extends RefCounted
## Cosmetic-only finish for imported Quaternius walkers. No gameplay/collision changes.
const LOOKS := [
	[Color("#69505d"), Color("#343742"), Color("#534d46"), Color("#92977c")],
	[Color("#47616c"), Color("#303a40"), Color("#414345"), Color("#919486")],
	[Color("#756044"), Color("#433a36"), Color("#424942"), Color("#969576")],
]
const CHANNELS := ["Clothes", "DarkClothes", "Pants", "Skin"]
const ACCENTS := {"Face": Color("#262823"), "Hair": Color("#3b302c"), "Guts": Color("#754441"), "Bones": Color("#b9ad90")}

static func apply(instance: Node, variant: int = 0) -> int:
	# Both licensed rigs use one terminal Head joint. Imported clips rotate it,
	# but do not animate its scale; preserve neck attachment and facial weights.
	for item in instance.find_children("*", "Skeleton3D", true, false):
		var rig := item as Skeleton3D
		var head := rig.find_bone("Head")
		if head >= 0 and rig.get_bone_children(head).is_empty():
			rig.set_bone_pose_scale(head, rig.get_bone_rest(head).basis.get_scale() * Vector3(0.91, 0.95, 0.93))
	var changed := 0
	var palette: Array = LOOKS[posmod(variant, LOOKS.size())]
	for node in instance.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i) as StandardMaterial3D
			if source == null:
				continue
			var channel := CHANNELS.find(source.resource_name)
			if channel < 0 and not ACCENTS.has(source.resource_name):
				continue
			var finish := source.duplicate() as StandardMaterial3D
			finish.albedo_color = palette[channel] if channel >= 0 else ACCENTS[source.resource_name]
			finish.roughness = 0.85
			part.set_surface_override_material(i, finish)
			changed += 1
	return changed
