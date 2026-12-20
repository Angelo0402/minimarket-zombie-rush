extends Node3D
## The lobby avatar uses the project courier's rig and original art, not a
## running combat scene. Only local appearance can be previewed.
const Rig=preload("res://character_skeleton.gd")
const Articulation=preload("res://hero_articulation.gd")
const Courier=preload("res://levels/hero_original_visual.gd")
const LookVisual=preload("res://wardrobe/lobby_look_visual.gd")
var body:Node3D
var head:Node3D
var arms:Array[Node3D]=[]
var age:=0.0
var rehearsal_phase:=0.0
var variant:=0
var look:=0

func _ready()->void:
	name="LocalPreviewHero"
	body=_joint(self,"Body",Vector3.ZERO)
	head=_joint(body,"Head",Vector3(0,1.30,0))
	for i in 2:
		var side:="L" if i==0 else "R"
		var sign_value:=-1.0 if i==0 else 1.0
		arms.append(_joint(body,"Arm"+side,Vector3(sign_value*0.42,0.89,-0.10)))
		_joint(self,"Leg"+side,Vector3(sign_value*0.16,0.65,0))
	var skeleton:=Rig.attach_to(self,body,head,arms[0],arms[1])
	Articulation.install(self,skeleton)
	Courier.install(self,skeleton)
	for arm in arms:
		arm.rotation.x=-0.55
	apply_look(variant,look)

func _joint(parent:Node3D,label:String,loc:Vector3)->Node3D:
	var node:=Node3D.new()
	node.name=label
	node.position=loc
	parent.add_child(node)
	return node

func apply_look(index:int,preset:int)->void:
	if LookVisual.apply(self,index,preset):
		variant=index
		look=preset

func _process(dt:float)->void:
	age+=dt
	body.position.y=sin(age*2.2)*0.015
	head.rotation.y=sin(age*0.60)*0.060
	for i in arms.size():
		arms[i].rotation.z=sin(age*2.2+float(i)*0.68)*0.024+0.06*(1.0 if i==1 else -1.0)


func rehearsal_step(delta:Vector3,dt:float)->void:
	var distance:=Vector2(delta.x,delta.z).length()
	rehearsal_phase=fposmod(rehearsal_phase+distance*TAU/1.75,TAU)
	var moving:=distance>0.001
	var alpha:=minf(dt*8.0,1.0)
	for i in 2:
		var side:="L" if i==0 else "R"
		var leg:=get_node("Leg"+side) as Node3D
		var goal:=sin(rehearsal_phase+float(i)*PI)*0.52 if moving else 0.0
		leg.rotation.x=lerpf(leg.rotation.x,goal,alpha)
		head.rotation.x=lerpf(head.rotation.x,0.05 if moving else 0.0,alpha)
	var rig:=get_node("CharacterSkeleton") as Skeleton3D
	# The held D1 tree is disabled on purpose; copy just visual transforms
	# into this remote skeleton without turning any child processing on.
	for i in rig.controls.size():
		if is_instance_valid(rig.controls[i]):
			rig.set_bone_pose(i,rig.controls[i].transform)
