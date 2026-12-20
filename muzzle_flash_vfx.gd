extends Node3D
## Muzzle flash/light/kick wired to feel/night_feel_profile.gd per weapon
## (bloque3 Feel). Pistol values = shipped baseline, unchanged. Unknown
## weapon falls back to pistol profile. trigger() returns the shot feel
## (pitch/volume_db) so main plays the shot sound from the same profile.

const Feel:=preload("res://feel/night_feel_profile.gd")
var age:=1.0
var visual_light: OmniLight3D
var mount: Node3D
var anchor: Node3D
var local_offset:=Vector3.ZERO
var mount_pitch:=0.0
var shot_index:=0
var profile:Dictionary=Feel.muzzle_profile("pistol")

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

func trigger(point:Vector3, hero:Node3D, heading:float, weapon:Node3D, weapon_name:String="pistol")->Dictionary:
	if is_instance_valid(mount):
		mount.rotation.x=mount_pitch
	mount=weapon
	if is_instance_valid(mount):
		mount_pitch=mount.rotation.x
	anchor=hero
	local_offset=hero.to_local(point)
	age=0.0
	profile=Feel.shot_feel(weapon_name,shot_index)
	shot_index+=1
	global_position=point+Basis(Vector3.UP,heading)*Vector3(0,0,-0.08)
	global_rotation=Vector3(0.0,heading,float(profile.flash_roll))
	scale=Vector3.ONE*float(profile.flash_scale)
	visual_light.global_position=point
	visual_light.light_color=profile.light_color
	visual_light.light_energy=float(profile.light_energy)
	visual_light.omni_range=float(profile.light_range)
	show()
	return profile

func tick(dt:float)->void:
	var kick_s:=float(profile.kick_s)
	if age>kick_s:
		return
	age+=dt
	var light_s:=float(profile.light_s)
	var burst_s:=float(profile.burst_s)
	if is_instance_valid(anchor) and age<light_s:
		var point:=anchor.to_global(local_offset)
		visual_light.global_position=point
		global_position=point+Basis(Vector3.UP,anchor.global_rotation.y)*Vector3(0,0,-0.08)
		global_rotation.y=anchor.global_rotation.y
	if age<burst_s:
		scale=Vector3.ONE*float(profile.flash_scale)*(1.0-0.43*age/burst_s)
		rotation.z=float(profile.flash_roll)+age*9.0
	else:
		hide()
	visual_light.light_energy=float(profile.light_energy)*maxf(0.0,1.0-age/light_s)
	if is_instance_valid(mount):
		mount.rotation.x=mount_pitch+(float(profile.kick_rad)*sin(PI*clampf(age/kick_s,0.0,1.0)))
		if age>=kick_s:
			mount.rotation.x=mount_pitch
			mount=null
	if age>=kick_s:
		anchor=null
