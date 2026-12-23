extends RefCounted
## Local cover navigation for existing kinematic chasers, not a navmesh.
const WAIST:=0.71
const BODY_RADIUS:=0.24
const CORNER_PAD:=0.20
const NEXT_CORNER:= &"cover_turn"
const WallClearance=preload("res://levels/open_world_wall_clearance.gd")

static func sight_clear(g:Node3D,origin:Vector3,target:Vector3)->bool:
	var a:=origin+Vector3.UP*WAIST
	var b:=target+Vector3.UP*WAIST
	for body:AABB in g.map_boxes:
		if body.has_point(b) or body.intersects_segment(a,b)!=null:
			return false
	for car:Dictionary in g.cars:
		var body:AABB=car.volume
		if body.has_point(b) or body.intersects_segment(a,b)!=null:
			return false
	return true

static func _penetration(face:AABB,p:Vector3)->float:
	return minf(minf(p.x-face.position.x,face.end.x-p.x),minf(p.z-face.position.z,face.end.z-p.z))

static func first_solid(g:Node3D,origin:Vector3,target:Vector3,actor:Node3D=null)->AABB:
	var a:=origin+Vector3.UP*WAIST
	var b:=target+Vector3.UP*WAIST
	var segment:=b-a
	var best:=AABB()
	var t:=INF
	if segment.length_squared()<=0.000001:
		return best
	var extra:=WallClearance.extra_panels(g,actor)
	for idx in extra.size()+g.map_boxes.size():
		var raw:AABB=extra[idx] if idx<extra.size() else g.map_boxes[idx-extra.size()]
		# Grow just the horizontal footprint; a floor or canopy is not a wall.
		var z_pad:=WallClearance.padding(actor) if idx<extra.size() else BODY_RADIUS
		var body:=AABB(raw.position-Vector3(BODY_RADIUS,0,z_pad),raw.size+Vector3(BODY_RADIUS*2,0,z_pad*2))
		if body.has_point(a):
			# Within the expanded front panel allow lateral/outward exit, not
			# deeper wall-normal movement merely because the jamb is nearer.
			if z_pad>BODY_RADIUS and body.has_point(b) and absf(b.z-raw.get_center().z)<absf(a.z-raw.get_center().z)-.0005:
				return body
			# A legacy spawn on a prop edge can step out, never go deeper.
			if body.has_point(b) and _penetration(body,b)>_penetration(body,a)+0.0005:
				return body
			continue
		var hit:Variant=body.intersects_segment(a,b)
		if hit is Vector3:
			var offset:Vector3=hit-a
			var travel:=offset.dot(segment)
			if travel<t:
				t=travel
				best=body
	return best

static func normal_step(g:Node3D,origin:Vector3,target:Vector3,actor:Node3D=null)->Vector3:
	var constrained:Vector3=g.constrain_move(origin,target)
	if g.night_district or not first_solid(g,origin,constrained,actor).has_volume():
		return constrained
	return origin

static func remember_turn(g:Node3D,actor:Node3D,blocked:AABB,goal:Vector3)->Vector3:
	var from:=actor.position
	var toward:=goal-from
	var prefer_right:=int(actor.get_meta("alarm_slot",0))%2==0
	var best:=Vector3.INF
	var score:=INF
	for x in [blocked.position.x-CORNER_PAD,blocked.end.x+CORNER_PAD]:
		for z in [blocked.position.z-CORNER_PAD,blocked.end.z+CORNER_PAD]:
			var q:=Vector3(x,from.y,z)
			if q.distance_to(from)<CORNER_PAD or first_solid(g,from,q,actor).has_volume():
				continue
			if q.distance_to(g.constrain_move(q,q))>0.02:
				continue
			var detour:=q-from
			var side_positive:=toward.cross(detour).y>0.0
			var cost:=from.distance_to(q)+q.distance_to(goal)+(0.20 if prefer_right!=side_positive else 0.0)
			# Avoid revisiting the corner already cleared on the previous turn.
			var prior:Vector3=actor.get_meta(&"cover_last",Vector3.INF)
			if q.is_equal_approx(prior):
				cost+=2.5
			if cost<score:
				best=q
				score=cost
	if best.is_finite():
		actor.set_meta(NEXT_CORNER,best)
	return best
