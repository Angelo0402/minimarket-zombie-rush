extends RefCounted
## Render-only vertical offset. The actor root stays in the existing navigation lane.
const DURATION := 0.86
const DEPTH := 1.82
const META := &"entry_elapsed"

static func begin(actor: Node3D) -> void:
	actor.set_meta(META, 0.0)
	_apply_sink(actor, 0.0)

static func targetable(actor: Node3D) -> bool:
	return not actor.has_meta(META) or float(actor.get_meta(META)) >= DURATION * 0.65

static func step(actor: Node3D, dt: float) -> bool:
	if not actor.has_meta(META):
		return false
	var elapsed := minf(DURATION, float(actor.get_meta(META)) + maxf(0.0, dt))
	_apply_sink(actor, elapsed)
	if elapsed >= DURATION:
		actor.remove_meta(META)
	else:
		actor.set_meta(META, elapsed)
	return true

static func _apply_sink(actor: Node3D, elapsed: float) -> void:
	var body := actor.get_node_or_null("Body") as Node3D
	if body != null:
		body.position.y = -DEPTH * (1.0 - smoothstep(0.0, DURATION, elapsed))
		for leg_name in ["LegL", "LegR"]:
			var leg := actor.get_node_or_null(leg_name) as Node3D
			if leg != null:
				leg.position.y = 0.65 + body.position.y

static func visible_bounds(actor: Node3D, bounds: AABB) -> AABB:
	if not actor.has_meta(META):
		return bounds
	var body := actor.get_node_or_null("Body") as Node3D
	if body == null:
		return bounds
	var floor_y := actor.position.y
	bounds.position.y += body.position.y * actor.scale.y
	var top := bounds.end.y
	bounds.position.y = maxf(floor_y, bounds.position.y)
	bounds.size.y = maxf(0.0, top - bounds.position.y)
	return bounds
