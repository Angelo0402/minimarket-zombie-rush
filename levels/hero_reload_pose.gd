extends RefCounted
## Left-side presentation only. Caller supplies the real transaction progress.
static func step(player: Node3D, progress: float) -> void:
	var arm := player.get_node_or_null("Body/ArmL") as Node3D
	if not arm or (progress < 0.0 and not arm.has_meta(&"reload_rest")):
		return
	var elbow := arm.get_node("Elbow") as Node3D
	var hand := elbow.get_node("Hand") as Node3D
	if not arm.has_meta(&"reload_rest"):
		arm.set_meta(&"reload_rest", Vector2(arm.rotation.z, hand.rotation.y))
	var rest: Vector2 = arm.get_meta(&"reload_rest")
	var p := clampf(progress, 0.0, 1.0)
	var reach := smoothstep(0.0, 0.28, p) * (1.0 - smoothstep(0.66, 1.0, p))
	var settle := smoothstep(0.27, 0.54, p) * (1.0 - smoothstep(0.58, 0.92, p))
	arm.rotation.z = rest.x + 0.42 * reach
	# Gait rewrites this axis every tick before recoil and reload are layered.
	elbow.rotation.x -= 0.76 * reach + 0.18 * settle
	hand.rotation.y = rest.y - 0.32 * settle
	if progress < 0.0:
		arm.remove_meta(&"reload_rest")
