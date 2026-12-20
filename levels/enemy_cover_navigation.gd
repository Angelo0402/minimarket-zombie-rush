extends RefCounted
## Local cover navigation for existing kinematic chasers, not a navmesh.
const WAIST:=0.71
const BODY_RADIUS:=0.24
const CORNER_PAD:=0.20
const NEXT_CORNER:= &"cover_turn"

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

static func first_solid(g:Node3D,origin:Vector3,target:Vector3)->AABB:
	var a:=origin+Vector3.UP*WAIST
	var b:=target+Vector3.UP*WAIST
	var segment:=b-a
	var best:=AABB()
	var t:=INF
	if segment.length_squared()<=0.000001:
		return best
	var solids:Array[AABB]=[]
	solids.assign(g.map_boxes)
	# Cars block movement and sight, so they are cover too: without them a
	# chaser pressed on a car flank gets no corner detour and the side-step
	# fallback fights the wall slide forever (waves_smoke brute, bloque4).
	for car:Dictionary in g.cars:
		# Pad past constrain_move's 0.30 car margin: with only BODY_RADIUS
		# (0.24) a chaser pressed on the flank never reaches the solid, so
		# no detour is remembered and it oscillates in place.
		var volume:AABB=car.volume
		solids.append(AABB(volume.position-Vector3(0.12,0,0.12),volume.size+Vector3(0.24,0,0.24)))
	for raw:AABB in solids:
		# Grow just the horizontal footprint; a floor or canopy is not a wall.
		var body:=AABB(raw.position-Vector3(BODY_RADIUS,0,BODY_RADIUS),raw.size+Vector3(BODY_RADIUS*2,0,BODY_RADIUS*2))
		if body.has_point(a):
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

static func normal_step(g:Node3D,origin:Vector3,target:Vector3)->Vector3:
	var constrained:Vector3=g.constrain_move(origin,target)
	if g.night_district or not first_solid(g,origin,constrained).has_volume():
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
			if q.distance_to(from)<CORNER_PAD or first_solid(g,from,q).has_volume():
				continue
			# A chaser pressed inside the grown footprint passes the
			# penetration test toward far-side corners, but the straight
			# line crosses the solid itself: reject those corners.
			var shrink:=Vector3(minf(0.30,blocked.size.x*0.4),0,minf(0.30,blocked.size.z*0.4))
			var core:=AABB(blocked.position+shrink,blocked.size-shrink*2.0)
			if core.intersects_segment(from+Vector3.UP*WAIST,q+Vector3.UP*WAIST)!=null:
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
