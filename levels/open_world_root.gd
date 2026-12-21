extends "res://main.gd"
## Open-world-only hooks; older campaign and multiplayer keep the original game script.
const ServiceGate:=preload("res://levels/open_world_paid_gate.gd")
var service_gate:Node

func _ready()->void:
	super._ready()
	if is_open_world_run() and has_node("OpenWorldNorth") and is_instance_valid(ui):
		service_gate=ServiceGate.new()
		service_gate.setup(self)

func _input(e:InputEvent)->void:
	if is_instance_valid(service_gate) and service_gate.handle(e):
		get_viewport().set_input_as_handled()
		return
	super._input(e)

func constrain_move(old:Vector3,target:Vector3)->Vector3:
	if not is_instance_valid(service_gate) or minf(old.x,target.x)>-7.9 or minf(old.z,target.z)>92.0 or maxf(old.z,target.z)<88.5:
		return super.constrain_move(old,target)
	# Sweep each axis in small steps so a long dash cannot tunnel through the locked panel.
	var p:=Vector3(old.x,target.y,old.z)
	var steps:=maxi(1,ceili(Vector2(target.x-old.x,target.z-old.z).length()/.23))
	var delta:=(target-old)/float(steps)
	for i in steps:
		var x:=p+Vector3(delta.x,0,0)
		if not service_gate.blocks_walk(x): p=super.constrain_move(p,x)
		var z:=p+Vector3(0,0,delta.z)
		if not service_gate.blocks_walk(z): p=super.constrain_move(p,z)
	return p
