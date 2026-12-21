extends RefCounted
## A deliberately oversized standing box avoids admitting a clipped head/arm
## at a screen edge. Cover must be one certified opaque structural AABB.
const HALF_WIDTH := 0.82
const HEIGHT := 2.05

static func standing_corners(site: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	for x in [-HALF_WIDTH, HALF_WIDTH]:
		for y in [0.0, HEIGHT]:
			for z in [-HALF_WIDTH, HALF_WIDTH]:
				points.append(site + Vector3(x,y,z))
	return points

static func hidden(cam: Camera3D, planes: Array[Plane], interior_reference: Vector3, site: Vector3, opaque: Array[AABB]) -> bool:
	if not is_instance_valid(cam):
		return false
	var corners := standing_corners(site)
	for plane in planes:
		var reference_side := 1.0 if plane.distance_to(interior_reference) >= 0.0 else -1.0
		var entirely_out := true
		for p in corners:
			if plane.distance_to(p) * reference_side >= -0.025:
				entirely_out = false
				break
		if entirely_out:
			return true
	var eye := cam.global_position
	for wall in opaque:
		if wall.has_point(eye):
			continue
		var covered := true
		for p in corners:
			var hit: Variant = wall.intersects_segment(eye,p)
			if hit == null or (hit as Vector3).distance_squared_to(p) < 0.01:
				covered = false
				break
		if covered:
			return true
	return false
