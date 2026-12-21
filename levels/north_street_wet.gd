extends RefCounted
## Cosmetic only: a single batched plane, no collision or lights.
static func build(root: Node3D) -> void:
	if root.has_node("NorthWetStreet"):
		return
	var road := MeshInstance3D.new()
	road.name = "NorthWetStreet"
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(10.5, 46.0)
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://lighting/north_street_wet.gdshader")
	sheet.material = wet
	road.mesh = sheet
	road.position = Vector3(0, 0.019, 87)
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(road)
