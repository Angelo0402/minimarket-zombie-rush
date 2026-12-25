extends Skeleton3D
## Rigid skin for the intentionally blocky characters. The existing motion
## controllers author joint transforms; meshes consume the resulting bone poses.

var controls: Array[Node3D]=[]
var cached: Array[Transform3D]=[]
var market_guard:Script
var market_kind:=""
var market_targets:Array[Transform3D]=[]
var _driver_in_parent:Dictionary={}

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
	rig.add_joint("Leg_L",hip,actor.get_node("LegL"))
	rig.add_joint("Leg_R",hip,actor.get_node("LegR"))
	rig.reset_bone_poses()
	return rig

## Explicit opt-in for the local playable avatar. Existing motion paths,
## weapon instances and the shared zombie rig remain untouched.
static func attach_to_player(actor:Node3D, body:Node3D, head:Node3D, arm_l:Node3D, arm_r:Node3D)->Skeleton3D:
	var rig:Skeleton3D=load("res://character_skeleton.gd").new()
	rig.name="CharacterSkeleton"
	rig.process_priority=80
	actor.add_child(rig)
	var pelvis_id:int=rig.add_joint("Pelvis",-1,null)
	var spine_id:int=rig.add_joint("Spine",pelvis_id,body)
	var neck:=_player_driver(body,"Neck",Vector3(0,1.145,0))
	var neck_id:int=rig.add_joint("Neck",spine_id,neck)
	var head_id:int=rig.add_joint("Head",neck_id,head)
	var body_to_neck:=neck.transform.affine_inverse()
	rig._driver_in_parent[head_id]=body_to_neck
	rig.set_bone_rest(head_id,body_to_neck * head.transform)
	rig.add_joint("Arm_L",spine_id,arm_l)
	rig.add_joint("Arm_R",spine_id,arm_r)
	rig.add_joint("Leg_L",pelvis_id,actor.get_node("LegL"))
	rig.add_joint("Leg_R",pelvis_id,actor.get_node("LegR"))
	for side in ["L","R"]:
		var arm:=arm_l if side=="L" else arm_r
		var leg:=actor.get_node("Leg"+side) as Node3D
		var elbow:=_player_driver(arm,"Elbow",Vector3(0,0,0.012))
		var hand:=_player_driver(elbow,"Hand",Vector3(0,0,-0.155))
		var knee:=_player_driver(leg,"Knee",Vector3(0,-0.23,0))
		var foot:=_player_driver(knee,"Foot",Vector3(0,-0.23,0))
		var forearm_id:int=rig.add_joint("Forearm_"+side,rig.find_bone("Arm_"+side),elbow)
		rig.add_joint("Hand_"+side,forearm_id,hand)
		var shin_id:int=rig.add_joint("Shin_"+side,rig.find_bone("Leg_"+side),knee)
		rig.add_joint("Foot_"+side,shin_id,foot)
		var arm_mount:=rig.get_node("Visual_Arm_"+side) as Node3D
		var hand_mount:=rig.get_node("Visual_Hand_"+side) as Node3D
		for item in arm_mount.get_children():
			if item is Node3D and item.has_meta("held_item"):
				var local:Transform3D=item.transform
				item.reparent(hand_mount,false)
				item.transform=(elbow.transform * hand.transform).affine_inverse() * local
	rig.reset_bone_poses()
	rig.cached[head_id]=rig.get_bone_rest(head_id)
	return rig

static func _player_driver(parent:Node3D,label:String,offset:Vector3)->Node3D:
	var node:=Node3D.new()
	node.name=label
	node.position=offset
	parent.add_child(node)
	return node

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
	if not is_visible_in_tree():
		return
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
		if _driver_in_parent.has(idx):
			next=_driver_in_parent[idx] * next
		if weight<1.0:
			next=get_bone_rest(idx).interpolate_with(next,weight)
		if not next.is_equal_approx(cached[idx]):
			cached[idx]=next
			set_bone_pose(idx,next)
