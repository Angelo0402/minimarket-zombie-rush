extends Node3D

const BURST_SECONDS:=0.105
const LIGHT_SECONDS:=0.15
const KICK_SECONDS:=0.22
var age:=1.0
var visual_light: OmniLight3D
var mount: Node3D
var anchor: Node3D
var local_offset:=Vector3.ZERO
var mount_pitch:=0.0
var burst_scale:=1.0

func configure(game:Node, lamp:OmniLight3D)->void:
	visual_light=lamp
	visual_light.omni_range=5.0
	var pale:Material=game.arcade_glow(Color("#fff1be"))
	var amber:Material=game.arcade_glow(Color("#ffb552"))
	var angles:=[0.0,0.91,-0.75]
	for i in range(3):
		var mesh:MeshInstance3D=game.box(self,Vector3(0,0,-0.12),Vector3(0.033,0.022,0.38 if i==0 else 0.25),pale if i==0 else amber)
		mesh.rotation.x=angles[i]*0.63
		mesh.rotation.y=angles[i]*0.71
	hide()

func trigger(point:Vector3, hero:Node3D, heading:float, weapon:Node3D, size_scale:=1.0)->void:
	if is_instance_valid(mount):
		mount.rotation.x=mount_pitch
	mount=weapon
	if is_instance_valid(mount):
		mount_pitch=mount.rotation.x
	anchor=hero
	local_offset=hero.to_local(point)
	age=0.0
	global_position=point+Basis(Vector3.UP,heading)*Vector3(0,0,-0.08)
	global_rotation=Vector3(0.0,heading,0.0)
	burst_scale=size_scale
	scale=Vector3.ONE*burst_scale
	visual_light.global_position=point
	visual_light.light_color=Color("#ffbd76")
	visual_light.light_energy=3.2
	show()

func tick(dt:float)->void:
	if age>KICK_SECONDS:
		return
	age+=dt
	if is_instance_valid(anchor) and age<LIGHT_SECONDS:
		var point:=anchor.to_global(local_offset)
		visual_light.global_position=point
		global_position=point+Basis(Vector3.UP,anchor.global_rotation.y)*Vector3(0,0,-0.08)
		global_rotation.y=anchor.global_rotation.y
	if age<BURST_SECONDS:
		scale=Vector3.ONE*burst_scale*(1.0-4.1*age)
		rotation.z=age*9.0
	else:
		hide()
	visual_light.light_energy=3.2*maxf(0.0,1.0-age/LIGHT_SECONDS)
	if is_instance_valid(mount):
		mount.rotation.x=mount_pitch+(0.19*sin(PI*clampf(age/KICK_SECONDS,0.0,1.0)))
		if age>=KICK_SECONDS:
			mount.rotation.x=mount_pitch
			mount=null
	if age>=KICK_SECONDS:
		anchor=null
