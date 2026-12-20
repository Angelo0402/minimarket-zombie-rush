extends RefCounted
## Leads a D1 runner around the teal sedan if the actual padded movement
## bounds block pursuit. This only supplies waypoints, never positions.
const Cover=preload("res://levels/enemy_cover_navigation.gd")
const SEDAN:=Vector2(5.59,19.42)
const TURN:=&"d1_sedan_turn"
const REACH:=0.72
const EXTRA:=0.26

static func _clear(game:Node3D,a:Vector3,b:Vector3,body:AABB)->bool:
	return body.intersects_segment(a,b)==null and not body.has_point(b) and not Cover.first_solid(game,a,b).has_volume()

static func waypoint(game:Node3D,actor:Node3D,goal:Vector3)->Vector3:
	var pos:=actor.position
	if not goal.is_finite() or absf(pos.x-SEDAN.x)>2.15 or absf(pos.z-SEDAN.y)>2.92:
		actor.remove_meta(TURN)
		return Vector3.INF
	var bounds:=Rect2()
	for car:Dictionary in game.cars:
		var footprint:Rect2=car.footprint
		if footprint.get_center().distance_to(SEDAN)<0.10:
			bounds=footprint.grow(0.30)
			break
	if not bounds.has_area():
		return Vector3.INF
	var body:=AABB(Vector3(bounds.position.x,-1.0,bounds.position.y),Vector3(bounds.size.x,2.0,bounds.size.y))
	var delta:=goal-pos
	var close_probe:Vector3=pos+delta.limit_length(REACH)
	var next:Vector3=actor.get_meta(TURN,Vector3.INF)
	if body.intersects_segment(pos,goal)==null:
		actor.remove_meta(TURN)
		return Vector3.INF
	if next.is_finite() and pos.distance_to(next)>0.055 and _clear(game,pos,next,body):
		return next
	actor.remove_meta(TURN)
	if body.has_point(pos) or (not next.is_finite() and body.intersects_segment(pos,close_probe)==null):
		return Vector3.INF
	var corners:Array[Vector3]=[]
	for x in [bounds.position.x-EXTRA,bounds.end.x+EXTRA]:
		for z in [bounds.position.y-EXTRA,bounds.end.y+EXTRA]:
			corners.append(Vector3(x,pos.y,z))
	var cost:=INF
	var chosen:=Vector3.INF
	for first:Vector3 in corners:
		if pos.distance_to(first)<=0.055 or not _clear(game,pos,first,body) or game.constrain_move(first,first).distance_to(first)>0.02:
			continue
		if body.intersects_segment(first,goal)==null:
			var trial:=pos.distance_to(first)+first.distance_to(goal)
			if trial<cost:
				cost=trial
				chosen=first
			continue
		for second:Vector3 in corners:
			if second==first or not _clear(game,first,second,body) or body.intersects_segment(second,goal)!=null:
				continue
			var trial:=pos.distance_to(first)+first.distance_to(second)+second.distance_to(goal)
			if trial<cost:
				cost=trial
				chosen=first
	if chosen.is_finite():
		actor.set_meta(TURN,chosen)
	return chosen
