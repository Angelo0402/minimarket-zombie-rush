extends RefCounted
## Presentation follows the native emergence fraction, never a second clock.
const MOTION := preload("res://levels/open_world_walker_motion.gd")
const DEPTH := 1.93

static func apply(actor: Node3D, normalized: float) -> void:
	if not actor.has_meta(&"walker_visual"): return
	var mount := actor.get_meta(&"walker_visual") as Node3D
	var rig := actor.get_meta(&"walker_rig") as Skeleton3D
	var f := clampf(normalized,0.,1.)
	# Pin the authored idle sample. Cache on this mount, not the recycled actor.
	MOTION.pose(actor,&"Idle",0.)
	if not mount.has_meta(&"ground_base"):
		mount.set_meta(&"ground_base",mount.position)
		var idle: Array[Quaternion] = []
		for i in rig.get_bone_count(): idle.append(rig.get_bone_pose_rotation(i))
		mount.set_meta(&"ground_idle",idle)
	var base: Vector3 = mount.get_meta(&"ground_base")
	var idle: Array = mount.get_meta(&"ground_idle")
	mount.position = base + Vector3.DOWN * DEPTH * (1.-smoothstep(0.,1.,f))
	var effort := 1.-smoothstep(.68,1.,f)
	var left := effort * (0.5+0.5*cos(f*TAU*1.35))
	var right := effort-left
	var bends := {
		"Abdomen":Vector3(14.*effort,0.,0.), "Torso":Vector3(12.*effort,7.*(left-right),0.),
		"Neck":Vector3(-12.*effort,0.,0.),
		"UpperArm.L":Vector3(-38.*left,0.,8.*effort), "UpperArm.R":Vector3(-38.*right,0.,-8.*effort),
		"LowerArm.L":Vector3(-30.*right,0.,0.), "LowerArm.R":Vector3(-30.*left,0.,0.),
		"UpperLeg.L":Vector3(-25.*right,0.,0.), "UpperLeg.R":Vector3(-25.*left,0.,0.),
		"LowerLeg.L":Vector3(38.*right,0.,0.), "LowerLeg.R":Vector3(38.*left,0.,0.)
	}
	for key in bends:
		var index := rig.find_bone(actor.get_meta(&"walker_bone_aliases", {}).get(key,key))
		if index<0: continue
		var q: Quaternion = idle[index]
		var angles: Vector3 = bends[key]
		rig.set_bone_pose_rotation(index,q if f>=1. else (q*Quaternion.from_euler(angles*PI/180.)).normalized())
