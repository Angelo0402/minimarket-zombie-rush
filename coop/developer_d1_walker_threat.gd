extends RefCounted
## Host-only D1 Wave 1 targets and contact. Reuses the real map constraints,
## path helpers and ordinary walker Timeline without running campaign AI.
const Timeline:=preload("res://zombie_attack_timeline.gd")
const Cover:=preload("res://levels/enemy_cover_navigation.gd")
const DogDoor:=preload("res://levels/d1_dog_round.gd")
const Market:=preload("res://levels/market_block_expansion.gd")
const West:=preload("res://levels/west_service_lane.gd")
const Sedan:=preload("res://levels/d1_runner_car_detour.gd")
const REACH:=0.92
const RUNNER_REACH:=1.02
const RUNNER_DAMAGE:=8
const BRUTE_DAMAGE:=23
const BRUTE_REACH:=1.40
const ROUND_TWO_CHASE_RANGE:=28.0
const DAMAGE:=12
const DOOR_Z:=9.03
const PAID_GATE_Z:=33.48

static func nearest_peer(game:Node3D,origin:Vector3,poses:Dictionary,players:Dictionary,max_range:=INF)->int:
	var picked:=0
	var minimum:float=max_range*max_range
	for id:int in poses:
		var health:Dictionary=players.get(id,{})
		if int(health.get("hp",0))<=0:
			continue
		var p:Vector3=poses[id].position
		if not p.is_finite():
			continue
		# This paid partition is a hard reachability boundary, unlike
		# ordinary cover that can be navigated through the legal doorway.
		if (origin.z<PAID_GATE_Z)!=(p.z<PAID_GATE_Z) and is_instance_valid(game.paid_gate) and not game.paid_gate.is_open:
			continue
		var d:=origin.distance_squared_to(p)
		if d<minimum-0.00001 or (absf(d-minimum)<=0.00001 and (picked==0 or id<picked)):
			minimum=d
			picked=id
	return picked

static func contact_clear(game:Node3D,a:Vector3,b:Vector3)->bool:
	return Cover.sight_clear(game,a,b) and not West.blocked(a,b) and not Market.crosses(a,b,0.0,true)

static func _door_route(origin:Vector3,target:Vector3)->Vector3:
	if target.z>=DOOR_Z:
		return DogDoor.store_exit_waypoint(origin,target,DOOR_Z)
	var mirrored_origin:=Vector3(origin.x,origin.y,2.0*DOOR_Z-origin.z)
	var mirrored_target:=Vector3(target.x,target.y,2.0*DOOR_Z-target.z)
	var mirrored:=DogDoor.store_exit_waypoint(mirrored_origin,mirrored_target,DOOR_Z)
	return Vector3(mirrored.x,mirrored.y,2.0*DOOR_Z-mirrored.z) if mirrored.is_finite() else Vector3.INF

static func _travel(game:Node3D,actor:Node3D,target:Vector3,dt:float)->void:
	var origin:=actor.position
	var goal:=_door_route(origin,target)
	var corridor:=goal.is_finite()
	var portal:=corridor
	if not corridor:
		if West.needs_connection(origin,target):
			goal=West.connection(origin,target)
		elif is_instance_valid(game.paid_gate):
			goal=game.paid_gate.pursuit_waypoint(origin,target)
	portal=portal or goal.is_finite()
	if not goal.is_finite():
		goal=target
	if maxf(origin.z,goal.z)>Market.START_Z and not corridor:
		var clock:=float(actor.get_meta(&"threat_route_clock",0.0))+dt
		actor.set_meta(&"threat_route_clock",clock)
		goal=origin+Market.heading(actor,goal,clock,true)
	if not portal and String(actor.get_meta(&"kind",""))=="runner":
		var turn:=Sedan.waypoint(game,actor,goal)
		if turn.is_finite():
			goal=turn
			actor.remove_meta(Cover.NEXT_CORNER)
	var delta:=goal-origin
	if delta.length_squared()<0.000001:
		return
	if corridor:
		actor.remove_meta(Cover.NEXT_CORNER)
	var direction:=delta.normalized()
	var stride:=minf(delta.length(),float(actor.get_meta("speed",1.24))*dt)
	game.step_around_cars(actor,direction,stride,goal)
	var moved:=origin.distance_to(actor.position)
	actor.set_meta(&"wave_threat_stride",clampf(moved/maxf(stride,0.0001),0.0,1.0))
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(direction.x,direction.z),minf(dt*12.0,1.0))

static func step(game:Node3D,actor:Node3D,dt:float,poses:Dictionary,players:Dictionary,round_two:=false,allow_brute:=false,allow_dog:=false)->int:
	if not is_instance_valid(actor):
		return 0
	actor.set_meta(&"wave_threat_stride",0.0)
	var kind:=String(actor.get_meta(&"kind",""))
	if kind!="walker" and not (round_two and kind=="runner") and not (allow_brute and kind=="brute") and not (allow_dog and kind=="dog"):
		return 0
	var reach:=RUNNER_REACH if kind in ["runner","dog"] else (BRUTE_REACH if kind=="brute" else REACH)
	var swing:=maxf(0.0,float(actor.get_meta("swing",0.0))-dt)
	actor.set_meta("swing",swing)
	var attack:=float(actor.get_meta("attack",-1.0))
	if attack>=0.0:
		var advance:=Timeline.advance(actor,"runner" if kind=="dog" else kind,dt)
		var victim:=int(actor.get_meta(&"wave_threat_attack_peer",0))
		if advance.finished:
			actor.set_meta("swing",0.14)
			actor.remove_meta(&"wave_threat_attack_peer")
		if advance.contact and victim!=0 and poses.has(victim) and int((players.get(victim,{}) as Dictionary).get("hp",0))>0:
			var target:Vector3=poses[victim].position
			if Timeline.ordinary_contact(actor.position.distance_to(target),reach,not contact_clear(game,actor.position,target)):
				return victim
		return 0
	var peer_id:=nearest_peer(game,actor.position,poses,players,ROUND_TWO_CHASE_RANGE if round_two else INF)
	actor.set_meta(&"wave_threat_target_peer",peer_id)
	if peer_id==0:
		return 0
	var target:Vector3=poses[peer_id].position
	var vector:=target-actor.position
	var clear:=contact_clear(game,actor.position,target)
	if vector.length()<=reach and clear:
		if swing<=0.0:
			actor.rotation.y=atan2(vector.x,vector.z)
			Timeline.begin(actor)
			actor.set_meta(&"wave_threat_attack_peer",peer_id)
	else:
		_travel(game,actor,target,dt)
	return 0
