extends RefCounted
const Motion:=preload("res://levels/open_world_walker_motion.gd")
const Timeline:=preload("res://zombie_attack_timeline.gd")

static func setup(actor:Node3D)->bool:
	if not actor.has_meta("walker_rig"): return false
	var rig:Skeleton3D=actor.get_meta("walker_rig")
	for k in ["Torso","Neck","UpperArm.L","UpperArm.R","LowerArm.L","LowerArm.R"]:
		if rig.find_bone(k)<0:return false
	Motion.pose(actor,&"Idle",0.)
	var base:Array[Quaternion]=[]
	for i in rig.get_bone_count():base.append(rig.get_bone_pose_rotation(i))
	actor.set_meta("crawl_base",base)
	actor.set_meta("crawl_prev",actor.position)
	actor.set_meta("crawl_phase",0.)
	var mount:Node3D=actor.get_meta("walker_visual")
	mount.rotation.x=1.36
	mount.scale*=.85
	mount.position=Vector3(0,.042,-.748)
	tick(actor,0.)
	return true

static func tick(actor:Node3D,_dt:float)->void:
	if not actor.has_meta("crawl_base") or actor.get_meta("walker_dead",false):return
	var rig:Skeleton3D=actor.get_meta("walker_rig")
	var base:Array=actor.get_meta("crawl_base")
	var prev:Vector3=actor.get_meta("crawl_prev",actor.position)
	var d:=Vector2(prev.x-actor.position.x,prev.z-actor.position.z).length()
	var phase:float=actor.get_meta("crawl_phase",0.)
	if d<.4:phase=fposmod(phase+d*TAU/.85,TAU)
	actor.set_meta("crawl_phase",phase)
	actor.set_meta("crawl_prev",actor.position)
	var s:=sin(phase)
	var t:=float(actor.get_meta("attack",-1.))
	var timing:=Timeline.timing(str(actor.get_meta("kind","walker")))
	var contact:=(timing.x+timing.w)/Timeline.TICKS_PER_SECOND
	var end:=(timing.x+timing.y+timing.z)/Timeline.TICKS_PER_SECOND
	var swipe:=smoothstep(contact*.3,contact,t)*(1.-smoothstep(contact,end,t))
	var angles:={"Torso":Vector3(-.20,.09*s,0),"Neck":Vector3(-.85,-.07*s,0),"UpperArm.L":Vector3(-1.10+.40*s,0,-.14),"UpperArm.R":Vector3(-1.10-.40*s-.28*swipe,0,.14),"LowerArm.L":Vector3(-.42-.25*s,0,0),"LowerArm.R":Vector3(-.42+.25*s,0,0)}
	for k in angles:
		var i:=rig.find_bone(k)
		rig.set_bone_pose_rotation(i,(base[i]*Quaternion.from_euler(angles[k])).normalized())

# Native root fall and rewards retain their timeline. The prone skin drops
# only the remaining ground clearance, independent of a wall-redirected fall.
static func death(actor:Node3D,fall:Tween)->void:
	if not actor.has_meta("crawl_base") or not actor.has_meta("walker_visual"):return
	actor.set_meta("walker_dead",true)
	var mount:Node3D=actor.get_meta("walker_visual")
	var start:=mount.global_transform
	var keep_prone:=func(progress:float)->void:
		if is_instance_valid(mount):
			var pose:=start
			pose.origin.y-=.018*progress
			mount.global_transform=pose
	fall.tween_method(keep_prone,0.,1.,.47)
