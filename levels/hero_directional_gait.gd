extends RefCounted
## Pose the gameplay actor from collision-resolved displacement, never from input.
static func step(player: Node3D, local: Vector3, dt: float) -> void:
	if dt <= 0.0:
		return
	var flat := Vector2(local.x, -local.z)
	var distance := flat.length()
	var phase := float(player.get_meta(&"hero_phase", 0.0))
	var direction: Vector2 = player.get_meta(&"hero_gait_direction", Vector2.ZERO)
	var blend := 1.0 - exp(-13.0 * dt)
	if distance > 0.00001:
		phase = fposmod(phase + distance * TAU / 1.45, TAU)
		direction = direction.lerp(flat / distance, blend)
	var target := clampf(distance / (dt * 3.6), 0.0, 1.0)
	var amp := lerpf(float(player.get_meta(&"hero_gait_amount", 0.0)), target, blend)
	if target < 0.001 and amp < 0.001:
		amp = 0.0
	player.set_meta(&"hero_phase", phase)
	player.set_meta(&"hero_gait_direction", direction)
	player.set_meta(&"hero_gait_amount", amp)
	for i in range(2):
		var leg := player.get_node("LegL" if i == 0 else "LegR") as Node3D
		var knee := leg.get_node("Knee") as Node3D
		var foot := knee.get_node("Foot") as Node3D
		var cycle := phase + PI * i
		var stride := sin(cycle) * amp
		leg.rotation.x = stride * .46 * direction.y
		leg.rotation.z = stride * .29 * direction.x
		knee.rotation.x = -maxf(0.0, cos(cycle)) * .57 * amp
		foot.rotation.x = (-leg.rotation.x - knee.rotation.x) * .65
		foot.rotation.z = -leg.rotation.z * .72
	var body := player.get_node("Body")
	var swing := sin(phase) * amp
	(body.get_node("ArmL/Elbow") as Node3D).rotation.x = -.12 * amp + swing * .09
	(body.get_node("Neck") as Node3D).rotation.z = swing * .022
	# Preserve A1’s subtle right elbow motion. Counter-rotate the wrist so
	# locomotion does not change the weapon heading; combat owns recoil.
	var firing := body.get_node("ArmR/Elbow") as Node3D
	var wrist := firing.get_node("Hand") as Node3D
	firing.rotation.x = swing * .027
	wrist.rotation.x = -firing.rotation.x
