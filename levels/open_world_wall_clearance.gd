extends RefCounted
## Enemy-only clearance around the front wall, including the barricaded
## window. The actual boarded-entry route owns its crossing, and remains exempt.
const LEFT:=AABB(Vector3(-7.21,0,8.905),Vector3(5.78,3.8,.25))
const RIGHT:=AABB(Vector3(1.43,0,8.905),Vector3(5.78,3.8,.25))

static func extra_panels(g:Node3D,actor:Node3D)->Array[AABB]:
	if not is_instance_valid(actor) or not actor.get_meta(&"muse_zombie",false):return []
	if not g.is_open_world_run() or g.at_tower_landing():return []
	if actor.has_meta(&"d1_ground_elapsed") or actor.get_meta(&"d1_window_crossing",false) or actor.get_meta(&"crawler",false):return []
	if actor.get_meta(&"kind","") not in ["walker","runner","brute"]:return []
	var p:=actor.position
	if absf(p.x)>10.0 or absf(p.z-9.03)>4.0:return []
	return [LEFT,RIGHT]

static func padding(actor:Node3D)->float:
	return .91 if actor.get_meta(&"kind","")=="brute" else .84
