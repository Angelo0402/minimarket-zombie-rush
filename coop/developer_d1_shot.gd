extends RefCounted
## Original fictional D1 test handgun, using existing scene collision and
## ground-entry targetability. Never calls campaign Fire or its economy.
const Timeline:=preload("res://zombie_attack_timeline.gd")
const Ground:=preload("res://zombie_ground_entry.gd")
const CLIP:=12
const HIT_HP:=1
const WALKER_PAYOUT:=10
const CADENCE:=0.29
const RANGE:=26.25

static func resolve(game:Node3D,position:Vector3,yaw:float,pitch:float)->Dictionary:
	var basis:=Basis(Vector3.UP,yaw)
	var viewport_size:Vector2=game.get_viewport().get_visible_rect().size
	var ratio:=clampf(viewport_size.x/maxf(1.0,viewport_size.y)/float(game.SHOULDER_REFERENCE_ASPECT),0.78,1.28)
	var base:Vector3=game.SHOULDER_BOOM
	var pivot:=position+Vector3.UP*1.40
	var ideal:=position+basis*Vector3(base.x*ratio,base.y,base.z)
	var boom:=ideal-pivot
	var length:=boom.length()
	for wall:AABB in game.map_boxes:
		length=game.obstruction_distance(pivot,ideal,wall,length)
	for car:Dictionary in game.cars:
		length=game.obstruction_distance(pivot,ideal,car.volume,length)
	var eye:=pivot+boom.normalized()*length
	var sight:Vector3=(basis*Vector3(0.0,-float(game.SHOULDER_LOOK_DOWN)+pitch*11.0,-10.0)).normalized()
	var center:=position+Vector3.UP*1.03
	var tip:=position+basis*Vector3(0.43,1.03,-0.49)
	var block:Dictionary=game.nearest_contact(center,tip,true)
	var muzzle:=tip if int(block.kind)==0 else center+(tip-center).normalized()*maxf(0.0,center.distance_to(block.point)-0.025)
	var offset:=maxf(0.0,(muzzle-eye).dot(sight))
	var reference:Dictionary=game.nearest_contact(eye+sight*offset,eye+sight*31.0)
	var aim:Vector3=reference.point
	var direction:=(aim-muzzle).normalized()
	if muzzle.distance_squared_to(aim)<0.05 or direction.dot(sight)<0.0:
		direction=sight
	else:
		direction=(aim+sight*0.28-muzzle).normalized()
	var hit:Dictionary=game.nearest_contact(muzzle,muzzle+direction*RANGE)
	return {"from":muzzle,"to":hit.point,"kind":hit.kind,"actor":hit.get("actor")}

static func apply_walker_hit(game:Node3D,actor:Node3D)->int:
	return apply_live_hit(game,actor)

static func apply_live_hit(game:Node3D,actor:Node3D,allow_runner:=false,allow_brute:=false,allow_dog:=false)->int:
	# Preserve the original in-round actor list and terminal guard, but
	# deliberately do not enter solo damage/loot/score/advance branches.
	if not is_instance_valid(actor) or not game.dev_entry_built or not game.wave_actors.has(actor) or not Ground.targetable(actor):
		return -1
	var kind:=String(actor.get_meta(&"kind",""))
	if kind!="walker" and not (allow_runner and game.wave>=2 and game.wave<=4 and kind=="runner") and not (allow_brute and game.wave>=3 and game.wave<=4 and kind=="brute") and not (allow_dog and game.wave==5 and kind=="dog"):
		return -1
	var hp:=int(actor.get_meta(&"hp",0))
	if hp<=0:
		return -1
	hp=maxi(0,hp-HIT_HP)
	actor.set_meta(&"hp",hp)
	if hp==0:
		Timeline.mark_dead(actor)
		game.wave_actors.erase(actor)
		actor.hide()
		actor.queue_free()
	return hp
