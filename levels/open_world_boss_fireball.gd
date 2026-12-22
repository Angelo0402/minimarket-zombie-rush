extends RefCounted
## Manually advanced by the boss authority, never by a second physics clock.
const Art = preload("res://levels/open_world_boss_fire_art.gd")
const SPEED := 7.0
const RANGE := 20.0
const DAMAGE := 14
const IMPACT := &"boss_fire_impact"
const FIZZLE := 0.16
const SLOT := &"boss_fire_ball"

static func launch(g:Node3D,actor:Node3D,origin:Vector3,target:Vector3)->bool:
	if actor.has_meta(SLOT) or not origin.is_finite() or not target.is_finite() or origin.distance_squared_to(target)<0.001:
		return false
	var projectile:Node3D=Art.build()
	projectile.name="BossFireball"
	# Parent under the casting actor for automatic scene/death cleanup; global path remains independent.
	actor.add_child(projectile)
	projectile.top_level=true
	projectile.global_position=origin
	var direction:=origin.direction_to(target)
	projectile.look_at(target,Vector3.RIGHT if absf(direction.y)>0.99 else Vector3.UP)
	projectile.set_meta(&"direction",direction)
	projectile.set_meta(&"distance",0.0)
	projectile.set_meta(&"source",actor.global_position)
	actor.set_meta(SLOT,projectile)
	actor.set_meta(&"boss_fire_result","flight")
	Art.pose(projectile,"launch",0.0)
	return true

static func _dispose(actor:Node3D,key:StringName)->void:
	if not actor.has_meta(key): return
	var p=actor.get_meta(key)
	actor.remove_meta(key)
	if is_instance_valid(p):
		p.hide()
		p.queue_free()

static func clear(actor:Node3D)->void:
	if not is_instance_valid(actor): return
	_dispose(actor,SLOT)
	_dispose(actor,IMPACT)

static func _impact(actor:Node3D,p:Node3D,at:Vector3)->void:
	_dispose(actor,IMPACT)
	actor.remove_meta(SLOT) # cannot deal any further damage
	actor.set_meta(IMPACT,p)
	p.set_meta(&"impact_age",0.0)
	p.global_position=at
	Art.pose(p,"impact",0.0)

static func tick(g:Node3D,actor:Node3D,dt:float)->void:
	if not actor.has_meta(SLOT) and not actor.has_meta(IMPACT): return
	if actor.is_queued_for_deletion() or int(g.get("health"))<=0 or g.call("at_tower_landing"):
		clear(actor)
		return
	var lift=g.get("tower_lift")
	if is_instance_valid(lift) and lift.riding:
		clear(actor)
		return
	if dt<=0.: return
	if actor.has_meta(IMPACT):
		var fx:=actor.get_meta(IMPACT) as Node3D
		if is_instance_valid(fx):
			var elapsed:=float(fx.get_meta(&"impact_age"))+dt
			fx.set_meta(&"impact_age",elapsed)
			Art.pose(fx,"impact",elapsed/FIZZLE)
			if elapsed>=FIZZLE: _dispose(actor,IMPACT)
		else:
			_dispose(actor,IMPACT)
	if not actor.has_meta(SLOT): return
	var p:=actor.get_meta(SLOT) as Node3D
	if not is_instance_valid(p):
		_dispose(actor,SLOT)
		return
	var walked:=float(p.get_meta(&"distance"))
	var length:=minf(SPEED*dt,RANGE-walked)
	var start:=p.global_position
	var direction:Vector3=p.get_meta(&"direction")
	var finish:=start+direction*length
	var wall:Dictionary=g.call("nearest_contact",start,finish,true)
	var player:=g.get("player") as Node3D
	if not is_instance_valid(player):
		clear(actor)
		return
	var bounds:=AABB(player.global_position+Vector3(-0.38,0,-0.38),Vector3(0.76,1.80,0.76))
	var hit:Variant=start if bounds.has_point(start) else bounds.intersects_segment(start,finish)
	if int(wall.kind)!=0 and (not hit is Vector3 or start.distance_to(wall.point)<=start.distance_to(hit)+0.005):
		actor.set_meta(&"boss_fire_result","wall")
		_impact(actor,p,wall.point)
		return
	if hit is Vector3:
		var source:Vector3=p.get_meta(&"source")
		actor.set_meta(&"boss_fire_result","player")
		_impact(actor,p,hit)
		g.call("hurt_player",DAMAGE,source)
		return
	if walked+length>=RANGE-0.0001:
		actor.set_meta(&"boss_fire_result","expired")
		clear(actor)
		return
	p.global_position=finish
	p.set_meta(&"distance",walked+length)
	Art.pose(p,"flight",clampf((walked+length)/RANGE,0.,1.))
