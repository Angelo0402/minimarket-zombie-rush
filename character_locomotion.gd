extends RefCounted
## Organic walk/run for the rounded rig (reference-photo silhouette).
## Pose first: joints oscillate around a soft base pose (bent knee/elbow,
## slight torso lean), never around stiff rest zero.
## Anti-robot/penguin: C1-smooth pulses instead of maxf/absf kinks, phase
## lag down each chain (thigh->shin->foot, torso->head, arm->forearm->hand),
## slight L/R asymmetry + 2nd harmonic, lateral weight shift instead of a
## big same-phase roll. Phase advances by distance; amplitude eases in/out
## so starting/stopping never snaps.
## Player arms stay in aim pose (shooter): small opposite swing only.
## Zombies get legs here; their arms/body stay in zombie_motion.gd.
## Joint refs are cached in meta once: no array/string/path allocs per frame.

# Indices into the cached joint array.
const LEG_L:=0
const SHIN_L:=1
const FOOT_L:=2
const LEG_R:=3
const SHIN_R:=4
const FOOT_R:=5
const BODY:=6
const HEAD:=7
const ARM_L:=8
const FORE_L:=9
const HAND_L:=10
const ARM_R:=11
const FORE_R:=12
const HAND_R:=13

# Soft base pose the cycle is authored around.
const BASE_KNEE:=0.035
const BASE_ANKLE:=-0.03
const BASE_ELBOW:=-0.07
const BASE_WRIST:=0.04

static func _child(parent:Node3D,path:String)->Node3D:
	return parent.get_node_or_null(path) as Node3D if parent else null

static func _joints(a:Node3D)->Array:
	var cached:Array=a.get_meta("loco_joints",[])
	if cached.size()==14 and is_instance_valid(cached[BODY]):
		return cached
	var body:=_child(a,"Body")
	var leg_l:=_child(a,"LegL")
	var leg_r:=_child(a,"LegR")
	var shin_l:=_child(leg_l,"ShinL")
	var shin_r:=_child(leg_r,"ShinR")
	var arm_l:=_child(body,"ArmL")
	var arm_r:=_child(body,"ArmR")
	var fore_l:=_child(arm_l,"ForearmL")
	var fore_r:=_child(arm_r,"ForearmR")
	cached=[leg_l,shin_l,_child(shin_l,"FootL"),leg_r,shin_r,_child(shin_r,"FootR"),
		body,_child(body,"Head"),arm_l,fore_l,_child(fore_l,"HandL"),
		arm_r,fore_r,_child(fore_r,"HandR")]
	a.set_meta("loco_joints",cached)
	return cached

## Raised-cosine pulse through smoothstep: 0 at x=0, 1 at x=PI, C1 everywhere.
## Replaces maxf(0,-cos(x)) whose derivative kink read as robot/penguin.
static func _pulse(x:float)->float:
	var t:=0.5-0.5*cos(x)
	return t*t*(3.0-2.0*t)

static func animate(a:Node3D,amount:float,dt:float,running:bool)->void:
	var j:=_joints(a)
	var zombie:bool=bool(a.get_meta("is_zombie",false))
	var target:=clampf(amount,0.0,1.0)
	var blend:=float(a.get_meta("loco_blend",0.0))
	blend=move_toward(blend,target,dt*7.0)
	a.set_meta("loco_blend",blend)
	# Eased amplitude: limbs fade in/out of the base pose, no linear ramp.
	var eased:=blend*blend*(3.0-2.0*blend)
	var amp:=eased*(1.0 if running else 0.72)
	var phase:=float(a.get_meta("loco_phase",0.0))
	if blend>0.001:
		var speed:=3.75*target*(1.9 if running else 1.0)
		phase+=speed*dt/0.62*PI*0.5*(1.25 if running else 1.0)*(0.3+0.7*blend)
	a.set_meta("loco_phase",phase)
	var idle_phase:=float(a.get_meta("loco_idle",0.0))
	if not zombie:
		idle_phase+=dt*1.35
		a.set_meta("loco_idle",idle_phase)
	var rest:=1.0-eased
	var knee_amp:=1.0 if running else 0.68
	for side in 2:
		var ph:=phase if side==0 else phase+PI
		var asym:=1.0 if side==0 else 0.96
		var leg:Node3D=j[LEG_L if side==0 else LEG_R]
		if leg:
			leg.rotation.x=(sin(ph)*0.60+sin(ph*2.0)*0.03)*amp*asym
		var shin:Node3D=j[SHIN_L if side==0 else SHIN_R]
		if shin:
			# Knee arc lags the thigh, bends through swing, never backward.
			shin.rotation.x=BASE_KNEE+_pulse(ph-0.45)*knee_amp*amp*asym
		var foot:Node3D=j[FOOT_L if side==0 else FOOT_R]
		if foot:
			# Ankle arc lags the shin; idle toe-tap (alternating, smooth
			# pulse) keeps the resting pose alive for the player.
			var tap:=0.0 if zombie else 0.065*_pulse(idle_phase*1.09+(0.0 if side==0 else PI))*rest
			foot.rotation.x=BASE_ANKLE+(-sin(ph-0.35)*0.30+_pulse(ph+0.9)*0.22)*amp+tap
	if zombie:
		return
	# Flinch owns body/head/arm chain while active; legs keep cycling.
	if Time.get_ticks_msec()<=int(a.get_meta("flinch_until_ms",0)):
		return
	var breath:=sin(idle_phase)
	var lean:=(0.13 if running else 0.045)*amp
	var body:Node3D=j[BODY]
	if body:
		# Smooth double-bounce bob with a small crouch between steps,
		# lateral weight shift over the stance leg, lagged counter-roll.
		var bob:=_pulse(phase*2.0-0.6)*(0.05 if running else 0.032)*amp-0.012*amp
		body.position.y=bob+breath*0.008*rest
		body.position.x=sin(phase-0.25)*0.035*amp
		body.position.z=sin(phase*2.0)*0.008*amp
		# Player faces -Z: negative x leans INTO the run, like the photo.
		body.rotation.x=-lean+breath*0.018*rest
		body.rotation.y=-sin(phase-0.15)*0.085*amp+sin(phase*2.0)*0.012*amp
		body.rotation.z=sin(phase-0.35)*0.038*amp
	var head:Node3D=j[HEAD]
	if head:
		# Head follows the torso with lag, counter-pitches the lean so the
		# gaze stays forward, breathes and looks around at rest.
		head.rotation.x=lean*0.55+sin(phase*2.0-0.8)*0.02*amp+sin(idle_phase-0.6)*0.02*rest
		head.rotation.y=sin(phase-0.55)*0.04*amp+0.14*sin(idle_phase*0.42)*rest
		head.rotation.z=-sin(phase-0.5)*0.028*amp+0.03*sin(idle_phase*0.63)*rest
	for side in 2:
		var ph:=phase if side==0 else phase+PI
		var arm:Node3D=j[ARM_L if side==0 else ARM_R]
		if arm:
			# Opposite swing to the same-side leg, small enough that the
			# aim pose (and held weapon on ArmR) stays honest.
			arm.rotation.x=-sin(ph)*0.075*amp+breath*0.012*rest
			arm.rotation.z=(0.015 if side==0 else -0.015)*breath*rest
		var fore:Node3D=j[FORE_L if side==0 else FORE_R]
		if fore:
			# Elbow arc lags the shoulder; breathing lifts it at rest.
			fore.rotation.x=BASE_ELBOW+sin(ph-0.7)*0.11*amp+sin(idle_phase-0.4)*0.015*rest
		var hand:Node3D=j[HAND_L if side==0 else HAND_R]
		if hand:
			hand.rotation.x=BASE_WRIST+sin(ph-1.1)*0.07*amp
