extends RefCounted
## The lift changes active encounter location, never wave ownership. Live actors
## retain identity, HP, kill credit and queue; all movement is hidden by the lift.
const Landing:=preload("res://levels/open_world_tower_landing.gd")
const Ground:=preload("res://levels/d1_ground_emergence.gd")
const Visibility:=preload("res://levels/d1_spawn_visibility.gd")
const Attack:=preload("res://zombie_attack_timeline.gd")
const WalkerGround:=preload("res://levels/open_world_walker_ground_pose.gd")
const WalkerWindow:=preload("res://levels/open_world_walker_window_pose.gd")
const LOCAL_META:=&"tower_arcade_actor"
const FLOOR_META:=&"tower_floor_id"
const HATCH:=Vector3(59.5,0,76.0)
const ROOM_SITES:Array[Vector3]=[
	HATCH,Vector3(57.8,0,78.5),Vector3(60.8,0,79.0),Vector3(59.5,0,92.2),
	Vector3(57.8,0,90.0),Vector3(60.8,0,89.6),Vector3(59.6,0,86.5),
	Vector3(57.9,0,81.5),Vector3(60.9,0,84.6),Vector3(59.5,0,74.8)
]
const STREET_SITES:Array[Vector3]=[
	Vector3(0,0,78),Vector3(-3.4,0,81),Vector3(3.1,0,85),Vector3(-3.4,0,89),
	Vector3(0,0,93),Vector3(3.2,0,96),Vector3(-3.5,0,95),Vector3(0,0,70),
	Vector3(3.4,0,73),Vector3(-3.4,0,74),Vector3(0,0,102),Vector3(3.5,0,104)
]
static func _floor(g:Node3D)->int:
	if g.has_method("tower_floor_id"):return int(g.tower_floor_id())
	return 2 if g.at_tower_landing() else 1
static func actor_floor(actor:Node3D)->int:
	return int(actor.get_meta(FLOOR_META,2 if actor.get_meta(LOCAL_META,false) else 1))
static func solids(g:Node3D=null)->Array[AABB]:
	if is_instance_valid(g) and g.has_method("tower_floor_solids"):
		return g.tower_floor_solids()
	var result:Array[AABB]=Landing.VIEW_WALLS.duplicate()
	for c:Vector2 in Landing.CABINETS:
		result.append(AABB(Vector3(c.x-.55,0,c.y-.57),Vector3(1.1,2.2,1.14)))
	return result
static func sight_clear(a:Vector3,b:Vector3,g:Node3D=null)->bool:
	var p:=a+Vector3.UP*.71
	var q:=b+Vector3.UP*.71
	for box in solids(g):
		if box.has_point(q) or box.intersects_segment(p,q)!=null:return false
	return true
static func active(g:Node3D,actor:Node3D)->bool:
	if not is_instance_valid(actor):return false
	if not is_instance_valid(g.tower_lift):return true
	if g.tower_lift.riding:return false
	return actor_floor(actor)==_floor(g)
static func free_room(g:Node3D,site:Vector3,min_range:float,exclude:Node3D=null)->bool:
	var valid:bool=g.tower_floor_valid(site) if g.has_method("tower_floor_valid") else Landing.valid(site)
	if not valid or site.distance_to(g.player.position)<min_range:return false
	for actor:Node3D in g.wave_actors:
		if actor==exclude or not is_instance_valid(actor) or actor_floor(actor)!=_floor(g):continue
		if actor.position.distance_to(site)<1.65:return false
	return true
static func select_room(g:Node3D,allow_ground:bool)->Dictionary:
	var ground:=Vector3.INF
	var cam:Camera3D=g.camera
	var cover:=solids(g)
	for i in ROOM_SITES.size():
		var site:=ROOM_SITES[(i+g.horde_spawned)%ROOM_SITES.size()]
		if not free_room(g,site,3.6):continue
		if allow_ground and _floor(g)==2 and site.is_equal_approx(HATCH):
			return {"site":site,"ground":true}
		if not is_instance_valid(cam) or Visibility.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.0,site,cover):
			return {"site":site,"ground":false}
		if allow_ground and not ground.is_finite():ground=site
	return {"site":ground,"ground":ground.is_finite()}
static func get_hatch(g:Node3D)->Node3D:
	return g.tower_landing.get_node_or_null("ArcadeServiceHatch") if is_instance_valid(g.tower_landing) else null
static func entrance(g:Node3D,site:Vector3)->void:
	if _floor(g)!=2:return
	var hatch:=get_hatch(g)
	if site.is_equal_approx(HATCH) and is_instance_valid(hatch):hatch.open_lid()
static func tick(g:Node3D)->void:
	if _floor(g)!=2:return
	var hatch:=get_hatch(g)
	if not is_instance_valid(hatch):return
	for actor:Node3D in g.wave_actors:
		if is_instance_valid(actor) and actor_floor(actor)==2 and actor.position.distance_to(HATCH)<.7 and actor.has_meta(Ground.ACTIVE):return
	hatch.fold_lid()
static func _finish_entry(g:Node3D,actor:Node3D)->void:
	if is_instance_valid(g.d1_boarded_entry) and g.d1_boarded_entry.actor==actor:
		g.d1_boarded_entry.release_route()
	if actor.has_meta(&"walker_window_presenting"):
		WalkerWindow.release(actor)
		actor.remove_meta(&"walker_window_presenting")
	if actor.has_meta(Ground.ACTIVE):
		Ground._pose(actor,1.0)
		actor.remove_meta(Ground.ACTIVE)
	if actor.has_meta(&"walker_ground_presenting"):
		WalkerGround.apply(actor,1.0)
		actor.remove_meta(&"walker_ground_presenting")
	Attack.cancel(actor)
	actor.set_meta("swing",.45)
	actor.set_meta("investigating",false)
	actor.set_meta("parked_car",-1)
	for key in [&"cover_turn",&"cover_last",&"cover_retry",&"yard_chase_stage"]:
		if actor.has_meta(key):actor.remove_meta(key)
	actor.rotation.x=0.
static func _street_site(g:Node3D,actor:Node3D)->Vector3:
	for site in STREET_SITES:
		if not g.horde_site_clear(site):continue
		return site
	return Vector3.INF
static func _room_site(g:Node3D,actor:Node3D)->Vector3:
	for site in ROOM_SITES:
		if free_room(g,site,3.6,actor):return site
	return Vector3.INF
static func transfer(g:Node3D,upstairs:bool)->void:
	transfer_floor(g,1 if upstairs else 2,2 if upstairs else 1)
static func transfer_floor(g:Node3D,old_floor:int,new_floor:int)->void:
	if old_floor==new_floor or new_floor!=_floor(g):return
	var upstairs:=new_floor>1
	for actor:Node3D in g.wave_actors:
		if not is_instance_valid(actor):continue
		if actor_floor(actor)==new_floor:
			_restore_visible(actor)
			continue
		if actor.get_meta(&"street_boss",false):
			_park_visual(actor)
			continue
		var site:=_room_site(g,actor) if upstairs else _street_site(g,actor)
		if not site.is_finite():
			# Normal cap is five actors and there are ten clear room sites;
			# never force an invalid/colliding destination if room is full.
			_park_visual(actor)
			continue
		_finish_entry(g,actor)
		_restore_visible(actor)
		actor.set_meta(FLOOR_META,new_floor)
		actor.set_meta(LOCAL_META,upstairs)
		actor.position=site
		actor.rotation.y=atan2(g.player.position.x-site.x,g.player.position.z-site.z)
		if not actor.get_meta(&"firehound",false) and not actor.get_meta(&"crawler",false) and actor.has_node("Body"):
			Ground.begin(actor)
			if actor.has_meta(&"walker_player"):
				actor.set_meta(&"walker_ground_presenting",true)
				WalkerGround.apply(actor,0.0)
			if upstairs:entrance(g,site)
	if old_floor==2:
		var hatch:=get_hatch(g)
		if is_instance_valid(hatch):hatch.reset_closed()
# Upper rooms share staging coordinates. An inactive actor must not be rendered
# there just because the active model occupies the same physical space.
static func _park_visual(actor:Node3D)->void:
	if not actor.has_meta(&"tower_prior_visibility"):
		actor.set_meta(&"tower_prior_visibility",actor.visible)
	actor.hide()
static func _restore_visible(actor:Node3D)->void:
	if actor.has_meta(&"tower_prior_visibility"):
		actor.visible=bool(actor.get_meta(&"tower_prior_visibility"))
		actor.remove_meta(&"tower_prior_visibility")
static func advance_actor(g:Node3D,actor:Node3D,heading:Vector3,distance:float,goal:Vector3)->void:
	if distance<=0.0001:return
	var origin:=actor.position
	var desired:Vector3=g.constrain_move(origin,origin+heading*distance)
	if origin.distance_to(desired)>=distance*.35:
		actor.position=desired
		return
	# Cabinets flank a continuous central aisle; move out into the aisle,
	# then resume the shared chase. No teleport or wall bypass.
	var toward:=Vector3(59.5-origin.x,0,0)
	if toward.length_squared()>.04:
		desired=g.constrain_move(origin,origin+toward.normalized()*distance)
		if origin.distance_squared_to(desired)>0.000001:actor.position=desired
		return
	if goal.is_finite():
		var along:=Vector3(0,0,signf(goal.z-origin.z))
		actor.position=g.constrain_move(origin,origin+along*distance)
