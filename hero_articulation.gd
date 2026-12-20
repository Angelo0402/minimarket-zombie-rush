extends RefCounted
## Extend only the playable model after character art is installed.
## Existing controls, hitbox, gaze, camera and all weapon node identities survive.
static func install(actor:Node3D, rig:Skeleton3D)->void:
	if rig.find_bone("Shin_L") >= 0:
		return
	for side in ["L","R"]:
		var leg:Node3D=actor.get_node("Leg"+side)
		var arm:Node3D=actor.get_node("Body/Arm"+side)
		var knee:=driver(leg,"Knee",Vector3(0,-0.23,0))
		var foot:=driver(knee,"Foot",Vector3(0,-0.23,0))
		var elbow:=driver(arm,"Elbow",Vector3(0,0,0.012))
		var hand:=driver(elbow,"Hand",Vector3(0,0,-0.155))
		var shin_id:int=rig.call("add_joint","Shin_"+side,rig.find_bone("Leg_"+side),knee)
		rig.call("add_joint","Foot_"+side,shin_id,foot)
		var fore_id:int=rig.call("add_joint","Forearm_"+side,rig.find_bone("Arm_"+side),elbow)
		rig.call("add_joint","Hand_"+side,fore_id,hand)
		var thigh:Node3D=rig.get_node("Visual_Leg_"+side)
		var shin:Node3D=rig.get_node("Visual_Shin_"+side)
		var ankle:Node3D=rig.get_node("Visual_Foot_"+side)
		var upper:Node3D=rig.get_node("Visual_Arm_"+side)
		var fore:Node3D=rig.get_node("Visual_Forearm_"+side)
		var palm:Node3D=rig.get_node("Visual_Hand_"+side)
		for node in thigh.get_children():
			# Foot detail is authored as rigid MultiMesh sets in thigh space.
			if node is MultiMeshInstance3D:
				move_to(node,ankle,Vector3(0,-0.46,0))
			elif node is MeshInstance3D and node.mesh is BoxMesh:
				if node.position.y < -0.40:
					move_to(node,ankle,Vector3(0,-0.46,0))
				else:
					block(shin,node,Vector3(0,-0.11,0),Vector3(0.235,0.23,0.26))
					resize(node,Vector3(0,-0.105,0),Vector3(0.25,0.25,0.28))
		for node in upper.get_children():
			if node.has_meta("held_item"):
				move_to(node,palm,Vector3(0,0,-0.143))
			elif node is MeshInstance3D and node.mesh is BoxMesh:
				block(fore,node,Vector3(0,0,-0.071),Vector3(0.17,0.19,0.16))
				block(palm,node,Vector3(0,0,-0.044),Vector3(0.17,0.18,0.112))
				resize(node,Vector3(0,0,0.118),Vector3(0.19,0.24,0.238))

static func driver(parent:Node3D,label:String,offset:Vector3)->Node3D:
	var node:=Node3D.new()
	node.name=label
	node.position=offset
	parent.add_child(node)
	return node

static func move_to(node:Node3D,target:Node3D,offset:Vector3)->void:
	var local:=node.transform
	node.reparent(target,false)
	local.origin-=offset
	node.transform=local

static func block(parent:Node3D,source:MeshInstance3D,center:Vector3,size:Vector3)->void:
	var node:=MeshInstance3D.new()
	node.material_override=source.material_override
	node.cast_shadow=source.cast_shadow
	node.mesh=source.mesh
	resize(node,center,size)
	parent.add_child(node)

static func resize(node:MeshInstance3D,center:Vector3,size:Vector3)->void:
	var previous:=node.mesh as BoxMesh
	var shape:=BoxMesh.new()
	shape.material=previous.material
	shape.size=size
	node.mesh=shape
	node.position=center
