extends RefCounted

const Emergence := preload("res://levels/d1_ground_emergence.gd")

# Center and map cover share the arena's coordinate space.
static func resolve(g, center:Vector3)->int:
	if not center.is_finite() or not g.wave_mode:
		return 0
	var seen := {}
	var count := 0
	for actor in g.wave_actors.duplicate():
		if not is_instance_valid(actor) or actor.is_queued_for_deletion() or not g.wave_actors.has(actor):
			continue
		if actor.has_meta(Emergence.ACTIVE) or int(actor.get_meta("hp",0))<=0:
			continue
		var id:int=actor.get_instance_id()
		var point:Vector3=actor.position+Vector3.UP*0.65
		if seen.has(id) or center.distance_squared_to(point)>9.0 or int(g.nearest_contact(center,point,true).kind)!=0:
			continue
		seen[id]=true
		g.hit_wave_enemy(actor,point,3,point-center,"echo_resonator")
		count+=1
	return count
