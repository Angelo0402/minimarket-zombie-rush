extends RefCounted
## Gameplay and pose share this deterministic timeline. Ticks are milliseconds
## so all legacy authored markers are exactly representable; they are not FPS.
const TICKS_PER_SECOND:=1000.0
const IDLE:="idle"
const CHASE:="chase"
const WINDUP:="windup"
const ACTIVE:="active"
const RECOVERY:="recovery"
const STAGGER:="stagger"
const DEAD:="dead"
# (windup, active, recovery, contact offset inside active)
const TIMING: Dictionary={
	"walker":Vector4i(370,180,380,117),
	"runner":Vector4i(250,140,310,91),
	"brute":Vector4i(640,160,510,104),
	"dog":Vector4i(210,120,260,70),
	"boss":Vector4i(640,160,510,104)
}

static func timing(kind:String)->Vector4i:
	return TIMING.get(kind,TIMING["walker"])

static func attack_shape(kind:String)->Vector3:
	var t:=timing(kind)
	return Vector3(t.x,t.y,t.z)/TICKS_PER_SECOND

static func attack_tick(seconds:float)->int:
	return int(floor(maxf(seconds,0.0)*TICKS_PER_SECOND+0.000001))

static func pose_state(kind:String,seconds:float,stride:float,stagger_age:float)->String:
	if seconds>=0.0:
		var t:=timing(kind)
		var tick:=attack_tick(seconds)
		if tick<t.x:
			return WINDUP
		if tick<t.x+t.y:
			return ACTIVE
		return RECOVERY
	if stagger_age<0.94:
		return STAGGER
	return CHASE if stride>0.0 else IDLE

static func begin(actor:Node3D)->void:
	actor.set_meta("attack",0.0)
	actor.set_meta("attack_contact_consumed",false)
	actor.set_meta("combat_pose",WINDUP)

static func cancel(actor:Node3D)->void:
	actor.set_meta("attack",-1.0)
	actor.set_meta("attack_contact_consumed",true)

static func mark_dead(actor:Node3D)->void:
	cancel(actor)
	actor.set_meta("combat_pose",DEAD)

static func advance(actor:Node3D,kind:String,dt:float)->Dictionary:
	var before:=float(actor.get_meta("attack",-1.0))
	if before<0.0:
		return {"contact":false,"finished":false,"elapsed":-1.0}
	var next:=before+maxf(dt,0.0)
	var t:=timing(kind)
	var prior_tick:=attack_tick(before)
	var current_tick:=attack_tick(next)
	var contact_tick:=t.x+t.w
	var contact:=not bool(actor.get_meta("attack_contact_consumed",false)) and prior_tick<contact_tick and current_tick>=contact_tick
	if contact:
		actor.set_meta("attack_contact_consumed",true)
	var finished:=current_tick>=t.x+t.y+t.z
	var elapsed:float=-1.0 if finished else next
	actor.set_meta("attack",elapsed)
	return {"contact":contact,"finished":finished,"elapsed":elapsed}

static func ordinary_contact(distance:float,reach:float,occluded:bool)->bool:
	return distance<reach+0.26 and not occluded
