extends RefCounted
## Restrained 3D HDR bloom; owns glow only. Unrecognized profiles fail closed.

static func apply(env: Environment, profile: String) -> void:
	if env == null:
		return
	var mode := profile.strip_edges().to_lower()
	if mode not in ["balanced", "quality"]:
		env.glow_enabled = false
		return
	var quality := mode == "quality"
	# A 0.25 resting LED stays dark; its 2.6–3.0 pulse can halo.
	# Keep the lower-energy street surface and ordinary clothing out of the pass.
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2 if quality else 1.35
	env.glow_hdr_scale = 1.0
	env.glow_hdr_luminance_cap = 4.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_normalized = false
	env.glow_intensity = 0.36 if quality else 0.26
	env.glow_strength = 0.85
	for level in range(7):
		env.set_glow_level(level, 0.0)
	env.set_glow_level(1, 0.55)
	env.set_glow_level(2, 0.35)
	if quality:
		env.set_glow_level(3, 0.1)
	env.glow_enabled = true
