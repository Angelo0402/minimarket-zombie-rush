extends Skeleton3D
## Rigid skin for the intentionally blocky characters. The existing motion
## controllers author joint transforms; meshes consume the resulting bone poses.

var controls: Array[Node3D]=[]
var cached: Array[Transform3D]=[]
var market_guard:Script
var market_kind:=""
var market_targets:Array[Transform3D]=[]

func enable_market_wall_guard(resolver:Script,kind:String)->void:
	market_guard=resolver
	market_kind=kind
	market_targets.resize(controls.size())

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

func _process(_dt:float)->void:
	var weight:=1.0
	if market_guard!=null:
		for i in controls.size():
			market_targets[i]=controls[i].transform if is_instance_valid(controls[i]) else Transform3D.IDENTITY
		var resolved:Dictionary=market_guard.guard(self,market_targets,market_kind)
		position=resolved.local_offset
		weight=resolved.weight
	for idx in range(controls.size()):
		var driver:=controls[idx]
		if not is_instance_valid(driver):
			continue
		var next:=driver.transform
		if weight<1.0:
			next=get_bone_rest(idx).interpolate_with(next,weight)
		if not next.is_equal_approx(cached[idx]):
			cached[idx]=next
			set_bone_pose(idx,next)
