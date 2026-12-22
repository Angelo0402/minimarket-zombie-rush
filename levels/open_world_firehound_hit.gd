extends RefCounted
## Local-space envelope of the articulated Firehound; muzzle faces +Z.
const BOUNDS:=AABB(Vector3(-.36,.04,-.80),Vector3(.72,1.02,1.80))

static func intersect(actor:Node3D,a:Vector3,b:Vector3)->Variant:
	var start:=actor.to_local(a)
	if BOUNDS.has_point(start): return a
	var hit:Variant=BOUNDS.intersects_segment(start,actor.to_local(b))
	return actor.to_global(hit) if hit is Vector3 else null
