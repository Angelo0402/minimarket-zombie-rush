extends RefCounted
## DEV-only presentation. No health, movement, camera, profile, or transport writes.
const REST:=&"dev_down_visual_rest"
const PHASE:=&"dev_down_visual_phase"
const RISE:=&"dev_down_visual_rise"
const RISE_SECONDS:=0.19
const PATHS:=["Body","Body/Head","Body/ArmL","Body/ArmR","Body/ArmL/Elbow","Body/ArmR/Elbow","Body/ArmL/Elbow/Hand","Body/ArmR/Elbow/Hand","LegL","LegR","LegL/Knee","LegR/Knee","LegL/Knee/Foot","LegR/Knee/Foot"]

static func pose(actor:Node3D,delta:Vector3,dt:float,down:bool)->void:
	if not is_instance_valid(actor):
		return
	if not down:
		if actor.has_meta(REST):
			_restore(actor,dt)
		return
	actor.remove_meta(RISE)
	if not actor.has_node("Body/Head") or not actor.has_node("LegL/Knee/Foot") or not actor.has_node("LegR/Knee/Foot"):
		return
	if not actor.has_meta(REST):
		var joints:Dictionary={}
		var held:Dictionary={}
		for p in PATHS:
			var node:=actor.get_node_or_null(p) as Node3D
			if node!=null:
				joints[p]=node.transform
		for node in actor.find_children("*","Node3D",true,false):
			if node.has_meta(&"held_item"):
				held[node.get_instance_id()]=node.visible
				node.hide()
		actor.set_meta(REST,{"joint":joints,"held":held})
		actor.set_meta(PHASE,0.0)
	var distance:=Vector2(delta.x,delta.z).length()
	var phi:=fposmod(float(actor.get_meta(PHASE,0.0))+distance*TAU/.69,TAU)
	actor.set_meta(PHASE,phi)
	var amount:=minf(maxf(dt,.001)*22.0,1.0)
	var pull:=sin(phi)
	var body:=actor.get_node("Body") as Node3D
	var head:=actor.get_node("Body/Head") as Node3D
	body.position=body.position.lerp(Vector3(.019*pull,.20+.026*cos(2.0*phi),.71),amount)
	body.rotation=body.rotation.lerp(Vector3(-1.43,0.0,-.058*pull),amount)
	head.rotation=head.rotation.lerp(Vector3(1.08,.062*pull,.05*pull),amount)
	for i in 2:
		var side:="L" if i==0 else "R"
		var lateral:=-1.0 if i==0 else 1.0
		var stroke:=pull*lateral
		var arm:=actor.get_node_or_null("Body/Arm"+side) as Node3D
		var elbow:=actor.get_node_or_null("Body/Arm"+side+"/Elbow") as Node3D
		var hand:=actor.get_node_or_null("Body/Arm"+side+"/Elbow/Hand") as Node3D
		var leg:=actor.get_node("Leg"+side) as Node3D
		var knee:=actor.get_node("Leg"+side+"/Knee") as Node3D
		var foot:=actor.get_node("Leg"+side+"/Knee/Foot") as Node3D
		if arm!=null:
			arm.rotation=arm.rotation.lerp(Vector3(1.19+.37*stroke,0.13*lateral,.34*lateral),amount)
		if elbow!=null:
			elbow.rotation=elbow.rotation.lerp(Vector3(.28+maxf(0.0,-stroke)*.37,.14*lateral,0),amount)
		if hand!=null:
			hand.rotation=hand.rotation.lerp(Vector3(-.24,.06*lateral,0),amount)
		leg.position=leg.position.lerp(Vector3(lateral*.182,.19+.020*stroke,.38+.04*stroke),amount)
		leg.rotation=leg.rotation.lerp(Vector3(-1.13+.16*stroke,.12*lateral,.13*lateral),amount)
		knee.rotation=knee.rotation.lerp(Vector3(.38+.16*maxf(0.0,stroke),0,0),amount)
		foot.rotation=foot.rotation.lerp(Vector3(-.20,.08*lateral,0),amount)

static func _restore(actor:Node3D,dt:float)->void:
	var saved:Dictionary=actor.get_meta(REST)
	var recovery:Dictionary=actor.get_meta(RISE,{})
	if recovery.is_empty():
		recovery={"start":{},"elapsed":0.0}
		for path:String in saved.joint:
			var node:=actor.get_node_or_null(path) as Node3D
			if node!=null:
				recovery.start[path]=node.transform
	recovery.elapsed=minf(RISE_SECONDS,float(recovery.elapsed)+maxf(dt,.001))
	actor.set_meta(RISE,recovery)
	var weight:=smoothstep(0.0,RISE_SECONDS,float(recovery.elapsed))
	for path:String in saved.joint:
		var node:=actor.get_node_or_null(path) as Node3D
		if node!=null:
			var start:Transform3D=recovery.start.get(path,saved.joint[path])
			node.transform=start.interpolate_with(saved.joint[path],weight)
	if float(recovery.elapsed)<RISE_SECONDS:
		return
	for id:int in saved.held:
		var node:=instance_from_id(id) as Node3D
		if is_instance_valid(node) and actor.is_ancestor_of(node) and node.has_meta(&"held_item"):
			node.visible=bool(saved.held[id])
	actor.remove_meta(REST)
	actor.remove_meta(PHASE)
	actor.remove_meta(RISE)
