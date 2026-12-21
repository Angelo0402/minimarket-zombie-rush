extends RefCounted

## A short-lived pair of crossed resonance hoops. No lights or collision.
static func burst(g: Node3D, at: Vector3) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	var bloom := Node3D.new()
	bloom.name = "EchoBloom"
	g.add_child(bloom)
	bloom.global_position = at
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.86
	hoop.outer_radius = 1.0
	hoop.rings = 24
	hoop.ring_segments = 6
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color = Color(1.1, 0.33, 1.4)
	hoop.material = tint
	for tilt in [0.25, 1.15]:
		var arc := MeshInstance3D.new()
		arc.mesh = hoop
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arc.rotation = Vector3(tilt, 0.4, -tilt)
		bloom.add_child(arc)
	bloom.scale = Vector3.ONE * 0.22
	var seq := bloom.create_tween()
	seq.tween_property(bloom, "scale", Vector3.ONE * 2.1, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	seq.tween_callback(bloom.queue_free)
