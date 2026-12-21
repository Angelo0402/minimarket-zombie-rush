extends Skeleton3D
## Rigid skin for the intentionally blocky characters. The existing motion
## controllers author joint transforms; meshes consume the resulting bone poses.
##
## Feel layer (Angelo 2026-12-21, asiento FEEL): pose first, animate from it.
## A small additive human layer rides ON TOP of the authored drivers without
## touching them: counter-rotating shoulders/hips, knee loading + swing flex,
## ankle heel-strike/toe-off, elbow lag, subtle double-bounce bob. Player
## keeps the two-hand aim from Angelo's photo (shoulders rolled in, elbows
## bent, wrists firm) with only a small opposite swing while moving. Zombies
## reach like humans, not rigid sticks: lagged shoulder pulse, elbows never
## locked straight, claw wrist droop, one arm lower, head lag.
## Safety: amplitude is ZERO at idle (weapon mount / lobby pose untouched),
## upper body fades out while flinch owns it (legs keep cycling), zombie
## layer fades during attack/recoil (contact reach stays authored), and the
## market wall guard still blends the final pose toward rest, so art never
## pushes through a wall. No arrays/dicts/strings allocated per frame: bone
## roles are cached once in a PackedInt32Array, offsets are value types.

var controls: Array[Node3D]=[]
var cached: Array[Transform3D]=[]
var market_guard:Script
var market_kind:=""
var market_targets:Array[Transform3D]=[]

# Bone role codes for the feel layer (cached once, see _cache_roles).
const R_SPINE:=1
const R_HEAD:=2
const R_ARM_L:=3
const R_ARM_R:=4
const R_LEG_L:=5
const R_LEG_R:=6
const R_FORE_L:=7
const R_FORE_R:=8
const R_HAND_L:=9
const R_HAND_R:=10
const R_SHIN_L:=11
const R_SHIN_R:=12
const R_FOOT_L:=13
const R_FOOT_R:=14
var feel_role:=PackedInt32Array()
var feel_amp:=0.0
var leg_l_idx:=-1
var feel_upper:=1.0

static func attach_to(actor:Node3D, body:Node3D, head:Node3D, arm_l:Node3D, arm_r:Node3D)->Skeleton3D:
	var rig:Skeleton3D=load("res://character_skeleton.gd").new()
	rig.name="CharacterSkeleton"
	# Controller movement first; push pose changes before the render update.
	rig.process_priority=80
	actor.add_child(rig)
	var hip:int=rig.add_joint("Pelvis",-1,null)
	var torso:int=rig.add_joint("Spine",hip,body)
	rig.add_joint("Head",torso,head)
	rig.add_joint("Arm_L",torso,arm_l)
	rig.add_joint("Arm_R",torso,arm_r)
	var leg_l:int=rig.add_joint("Leg_L",hip,actor.get_node("LegL"))
	var leg_r:int=rig.add_joint("Leg_R",hip,actor.get_node("LegR"))
	# Angelo 2026-12-20: full skeleton, pose then animate from it.
	# Elbow/wrist + knee/ankle drivers hang under arm/leg drivers (15 bones).
	for side in ["L","R"]:
		var arm_bone:int=rig.find_bone("Arm_"+side)
		var fore:Node3D=actor.get_node_or_null("Body/Arm"+side+"/Forearm"+side)
		if fore:
			var fb:int=rig.add_joint("Forearm_"+side,arm_bone,fore)
			var hand:Node3D=fore.get_node_or_null("Hand"+side)
			if hand:
				rig.add_joint("Hand_"+side,fb,hand)
		var shin:Node3D=actor.get_node_or_null("Leg"+side+"/Shin"+side)
		if shin:
			var sb:int=rig.add_joint("Shin_"+side,leg_l if side=="L" else leg_r,shin)
			var foot:Node3D=shin.get_node_or_null("Foot"+side)
			if foot:
				rig.add_joint("Foot_"+side,sb,foot)
	rig.reset_bone_poses()
	return rig

func add_joint(bone_label:String, parent_bone:int, driver:Node3D)->int:
	var idx:=add_bone(bone_label)
	if parent_bone>=0:
		set_bone_parent(idx,parent_bone)
	var initial:=driver.transform if is_instance_valid(driver) else Transform3D.IDENTITY
	set_bone_rest(idx,initial)
	set_bone_pose(idx,initial)
	controls.append(driver)
	cached.append(initial)
	if not is_instance_valid(driver):
		return idx
	var mount:=BoneAttachment3D.new()
	mount.name="Visual_"+bone_label
	mount.bone_idx=idx
	add_child(mount)
	# Store visual transforms in joint-local space. Leave animation drivers in
	# place so the current procedural motion and death tweens retain their paths.
	for child in driver.get_children():
		if child is MeshInstance3D or (child is Node3D and child.has_meta("held_item")):
			var relative:Transform3D=child.transform
			child.reparent(mount,false)
			child.transform=relative
	return idx

func enable_market_wall_guard(resolver:Script,kind:String)->void:
	market_guard=resolver
	market_kind=kind
	market_targets.resize(controls.size())

func _cache_roles()->void:
	feel_role.resize(get_bone_count())
	var names:=["Spine","Head","Arm_L","Arm_R","Leg_L","Leg_R","Forearm_L",
		"Forearm_R","Hand_L","Hand_R","Shin_L","Shin_R","Foot_L","Foot_R"]
	for i in names.size():
		var idx:=find_bone(names[i])
		if idx>=0:
			feel_role[idx]=i+1
	leg_l_idx=find_bone("Leg_L")

## Raised-cosine pulse: 0 at x=0, 1 at x=PI, C1 everywhere (no robot kink).
static func _pulse(x:float)->float:
	var t:=0.5-0.5*cos(x)
	return t*t*(3.0-2.0*t)

## Additive human offset for one bone. amp = gait amplitude (0 idle),
## upper = amp already faded by flinch, phase = authored gait clock.
func _feel(role:int,next:Transform3D,amp:float,upper:float,phase:float,zombie:bool)->Transform3D:
	if amp<0.001 or role==0:
		return next
	var left:=role==R_ARM_L or role==R_LEG_L or role==R_FORE_L or role==R_HAND_L or role==R_SHIN_L or role==R_FOOT_L
	var side:=-1.0 if left else 1.0
	var ph:=phase if left else phase+PI
	var e:=Vector3.ZERO
	var pos:=Vector3.ZERO
	match role:
		R_SPINE:
			if zombie:
				# Hunched sway: shoulders lag the hips, pitch breathes.
				e=Vector3(sin(phase)*0.030,sin(phase-0.4)*0.050,sin(phase-0.35)*0.035)*upper
				pos.y=(_pulse(phase*2.0-0.6)-0.5)*0.014*upper
			else:
				# Counter-rotation vs the legs + subtle double-bounce bob.
				e=Vector3(sin(phase*2.0-0.6)*0.012,sin(phase)*0.045,sin(phase-0.4)*0.020)*upper
				pos.y=(_pulse(phase*2.0-0.6)-0.5)*0.012*upper
				pos.x=sin(phase-0.25)*0.010*upper
		R_HEAD:
			if zombie:
				# Head lags the torso, slow droop tilt, never locked forward.
				e=Vector3(sin(phase*2.0-0.9)*0.025,-sin(phase-0.8)*0.060,sin(phase*0.5)*0.045)*upper
			else:
				# Gaze stabilization: counter-yaw/pitch against the spine.
				e=Vector3(sin(phase*2.0-0.9)*0.015,-sin(phase-0.5)*0.030,-sin(phase-0.5)*0.018)*upper
		R_ARM_L,R_ARM_R:
			if zombie:
				# Human reach: lagged pulse opposite the same-side leg, slow
				# inward wander, one shoulder droops lower than the other.
				e.x=sin(ph-0.6)*0.070*upper
				e.y=sin(phase*0.37+side*1.7)*0.050*upper
				e.z=(0.070 if left else -0.040)*upper
				pos.y=sin(ph-0.3)*0.010*upper
			else:
				# Two-hand aim (foto Angelo): shoulders rolled in toward the
				# grip, small opposite swing, alternating shoulder height.
				e.x=-sin(ph)*0.035*upper
				e.y=side*0.055*upper
				pos.y=sin(ph-0.3)*0.008*upper
		R_FORE_L,R_FORE_R:
			if zombie:
				# Elbow never locked straight: flex breathes with the reach.
				e.x=-(0.100+0.080*sin(ph-1.0))*upper
			else:
				# Bent elbows hold the grip up; lagged swing behind shoulder.
				e.x=(0.060+sin(ph-0.7)*0.050)*upper
		R_HAND_L,R_HAND_R:
			if zombie:
				# Claw wrist droop, lagging the forearm.
				e.x=-(0.120+0.060*sin(ph-1.5))*upper
				e.z=side*0.040*upper
			else:
				# Firm wrist on the grip, tiny lagged give.
				e.x=(-0.040+sin(ph-1.1)*0.030)*upper
		R_LEG_L,R_LEG_R:
			# Hip rolls slightly inward through swing (human, not penguin).
			e.y=side*0.030*_pulse(ph)*amp
			e.x=sin(ph)*0.030*amp
		R_SHIN_L,R_SHIN_R:
			# Knee: swing flex lagging the thigh + small loading flex in
			# stance. Always >= 0 extra: knees never bend backward.
			e.x=(_pulse(ph-0.45)*0.100+_pulse(ph+PI)*0.030)*amp
		R_FOOT_L,R_FOOT_R:
			if zombie:
				# Toe drag shuffle instead of a clean step.
				e.x=(sin(ph-0.4)*0.070-_pulse(ph+2.4)*0.060)*amp
			else:
				# Heel-strike dorsiflexion, then toe-off plantarflexion.
				e.x=(_pulse(ph-0.2)*0.050-_pulse(ph+2.4)*0.120-sin(ph-0.35)*0.040)*amp
	if e!=Vector3.ZERO:
		next.basis=next.basis*Basis.from_euler(e)
	next.origin+=pos
	return next

func _process(dt:float)->void:
	if feel_role.is_empty():
		_cache_roles()
	var actor:=get_parent() as Node3D
	var zombie:=false
	var phase:=0.0
	if actor!=null:
		zombie=bool(actor.get_meta("is_zombie",false))
		if zombie:
			phase=float(actor.get_meta("anim_clock",0.0))
			# Envelope from the authored leg swing: fades by itself during
			# attack (legs planted) and recoil, protecting contact reach.
			var swing:=0.0
			if leg_l_idx>=0 and leg_l_idx<controls.size() and is_instance_valid(controls[leg_l_idx]):
				swing=absf(controls[leg_l_idx].rotation.x)
			var target:=clampf(swing/0.45,0.0,1.0)
			target*=1.0-clampf(float(actor.get_meta("recoil",0.0)),0.0,1.0)*0.7
			feel_amp=target if target>feel_amp else move_toward(feel_amp,target,dt*1.4)
			feel_upper=1.0
		else:
			phase=float(actor.get_meta("loco_phase",0.0))
			var blend:=clampf(float(actor.get_meta("loco_blend",0.0)),0.0,1.0)
			var eased:=blend*blend*(3.0-2.0*blend)
			feel_amp=move_toward(feel_amp,eased,dt*8.0)
			# Flinch owns spine/head/arms: fade the upper layer out fast,
			# back in gently; legs keep their gait either way.
			var flinching:=Time.get_ticks_msec()<=int(actor.get_meta("flinch_until_ms",0))
			feel_upper=move_toward(feel_upper,0.0 if flinching else 1.0,dt*(30.0 if flinching else 5.0))
	var amp:=feel_amp
	var upper:=amp*feel_upper
	var weight:=1.0
	if market_guard!=null:
		for i in controls.size():
			market_targets[i]=_feel(feel_role[i],controls[i].transform,amp,upper,phase,zombie) if is_instance_valid(controls[i]) else Transform3D.IDENTITY
		var resolved:Dictionary=market_guard.guard(self,market_targets,market_kind)
		position=resolved.local_offset
		weight=resolved.weight
	for idx in range(controls.size()):
		var driver:=controls[idx]
		if not is_instance_valid(driver):
			continue
		var next:=_feel(feel_role[idx],driver.transform,amp,upper,phase,zombie)
		if weight<1.0:
			next=get_bone_rest(idx).interpolate_with(next,weight)
		if not next.is_equal_approx(cached[idx]):
			cached[idx]=next
			set_bone_pose(idx,next)
