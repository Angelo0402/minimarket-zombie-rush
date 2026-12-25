extends RefCounted
## Select native ACES without adding a post-process pass.
## Leave exposure, white point and authored night lighting on the Environment.

static func apply(env: Environment, _profile: String) -> void:
	if env == null:
		return
	# All quality profiles use the same color transform so changing quality
	# does not shift the appearance of the HUD-adjacent game world.
	if env.tonemap_mode != Environment.TONE_MAPPER_ACES:
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
