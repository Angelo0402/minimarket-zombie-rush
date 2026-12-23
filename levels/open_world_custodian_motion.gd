extends RefCounted
## Sample only the approved Custodian tracks. No animation clock or damage authority.
const Motion := preload("res://levels/open_world_boss_motion.gd")
const Fire := preload("res://levels/open_world_boss_fire.gd")
const Ground := preload("res://levels/d1_ground_emergence.gd")
const CAST_DURATION := Fire.CHARGE + Fire.RELEASE + Fire.RECOVERY

# Sample the upcoming cast pose before native combat reads the launch socket.
static func prepare_fire_pose(a: Node3D, dt: float) -> void:
	if a.has_meta(&"boss_player") and not a.has_meta(Ground.ACTIVE):
		_cast_pose(a, dt)

static func _cast_pose(a: Node3D, advance: float) -> bool:
	var age := maxf(0.0, float(a.get_meta(&"boss_fire_age", 0.0)) + advance)
	var elapsed: float
	match StringName(a.get_meta(&"boss_fire_phase", &"idle")):
		&"charge": elapsed = minf(age, Fire.CHARGE)
		&"release": elapsed = Fire.CHARGE + minf(age, Fire.RELEASE)
		&"recovery": elapsed = Fire.CHARGE + Fire.RELEASE + minf(age, Fire.RECOVERY)
		_: return false
	Motion.pose(a, &"FireballCast", elapsed / CAST_DURATION)
	return true

static func tick(a: Node3D, dt: float) -> void:
	if not a.has_meta(&"boss_player"): return
	var visual := a.get_meta(&"boss_visual") as Node3D
	if a.has_meta(Ground.ACTIVE):
		var phase := clampf(float(a.get_meta(Ground.ACTIVE)) / Ground.DURATION, 0.0, 1.0)
		if not a.has_meta(&"custodian_ground_rest_y"):
			a.set_meta(&"custodian_ground_rest_y", visual.position.y)
		var rest_y := float(a.get_meta(&"custodian_ground_rest_y"))
		visual.position.y = rest_y - Ground.DEPTH * (1.0 - smoothstep(0.08, 0.96, phase))
		a.set_meta(&"boss_last_position", Vector2(a.position.x, a.position.z))
		Motion.pose(a, &"GroundAscent", phase)
		return
	if a.has_meta(&"custodian_ground_rest_y"):
		visual.position.y = float(a.get_meta(&"custodian_ground_rest_y"))
		a.remove_meta(&"custodian_ground_rest_y")
	if _cast_pose(a, 0.0):
		a.set_meta(&"boss_last_position", Vector2(a.position.x, a.position.z))
	else:
		# Native implementation already uses distance/1.65, the full authoritative
		# brute strike window and .94s hit reaction; active casts are handled above.
		Motion.tick(a, dt)
