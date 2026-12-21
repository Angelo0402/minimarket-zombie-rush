extends RefCounted
## Presentation only. The gameplay fire transaction owns acceptance and ammunition.
const DURATION := 0.19

static func accept(player: Node3D) -> void:
	player.set_meta(&"hero_handgun_recoil_left", DURATION)

## Run after gait has written its absolute elbow/wrist X values.
static func step(player: Node3D, dt: float) -> void:
	var left := float(player.get_meta(&"hero_handgun_recoil_left", 0.0))
	if left <= 0.0:
		return
	var elbow := player.get_node_or_null("Body/ArmR/Elbow") as Node3D
	if elbow == null:
		return
	var wrist := elbow.get_node("Hand") as Node3D
	var support := player.get_node("Body/ArmL/Elbow") as Node3D
	var t := 1.0 - left / DURATION
	var kick := smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.13, 1.0, t))
	elbow.rotation.x -= 0.28 * kick
	wrist.rotation.x += 0.28 * kick
	support.rotation.x -= 0.13 * kick
	player.set_meta(&"hero_handgun_recoil_left", maxf(0.0, left - dt))
