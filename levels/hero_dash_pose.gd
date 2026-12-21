extends RefCounted

## Applied after the absolute gait pose every frame. No root or camera motion.
static func step(player: Node3D, dashing: bool, dt: float) -> void:
	if dt <= 0.0 or (not dashing and not player.has_meta(&"dash_pose_weight")):
		return
	var weight := float(player.get_meta(&"dash_pose_weight", 0.0))
	weight = move_toward(weight, 1.0 if dashing else 0.0, dt * (19.0 if dashing else 8.0))
	if weight <= 0.0:
		player.remove_meta(&"dash_pose_weight")
		return
	player.set_meta(&"dash_pose_weight", weight)
	for i in range(2):
		var leg := player.get_node("LegL" if i == 0 else "LegR") as Node3D
		var knee := leg.get_node("Knee") as Node3D
		var ankle := knee.get_node("Foot") as Node3D
		var reach := 0.36 if i == 0 else -0.24
		var tuck := -0.52 if i == 0 else -0.22
		leg.rotation.x += reach * weight
		knee.rotation.x += tuck * weight
		ankle.rotation.x -= (reach + tuck) * weight * 0.7
