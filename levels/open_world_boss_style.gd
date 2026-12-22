extends RefCounted
## Foreman's faded safety orange, charcoal workwear and olive complexion.
## Override only the live instance, never the imported mesh or its materials.
const PALETTE := {
	"Clothes": Color("#c0702e"), "DarkClothes": Color("#313b42"),
	"Pants": Color("#303e48"), "Skin": Color("#9baf79"),
	"Bones": Color("#d8c398"), "Brain": Color("#9a5a57"),
	"Guts": Color("#843934"),
}

static func apply(instance: Node) -> int:
	var changed := 0
	for node in instance.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i) as StandardMaterial3D
			if source == null or not PALETTE.has(source.resource_name):
				continue
			var finish := source.duplicate() as StandardMaterial3D
			finish.albedo_color = PALETTE[source.resource_name]
			finish.roughness = 0.88
			part.set_surface_override_material(i, finish)
			changed += 1
	return changed
