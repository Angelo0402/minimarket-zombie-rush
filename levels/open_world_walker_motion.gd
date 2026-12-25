extends RefCounted

const Timeline := preload("res://zombie_attack_timeline.gd")

# Manual posing: no independent animation clock can run while the street is suspended.
static func tick(a:Node3D,dt:float)->void:
	if not a.has_meta(&"walker_player") or a.get_meta(&"walker_dead",false): return
	var here:=Vector2(a.position.x,a.position.z)
	var prev:Vector2=a.get_meta(&"walker_last_position",here)
	var distance:=here.distance_to(prev)
	a.set_meta(&"walker_last_position",here)
	var runner:bool=a.get_meta(&"kind","")=="runner" and not a.has_meta(&"firehound")
	var muse:=bool(a.get_meta(&"muse_zombie",false))
	var heavy:bool=muse and a.get_meta(&"kind","")=="brute"
	var attack:=float(a.get_meta(&"attack",-1.0))
	var stagger:=float(a.get_meta(&"vfx_stagger_age",1.0))
	if attack>=0.0:
		var attack_kind:="brute" if heavy else ("runner" if runner else "walker")
		var t:=Timeline.attack_shape(attack_kind)
		var phase:=clampf(attack/(t.x+t.y+t.z),0.,1.)
		if muse:
			var timing:=Timeline.timing(attack_kind)
			var contact:=float(timing.x+timing.w)/Timeline.TICKS_PER_SECOND
			# Blender keys span frames 1..24; authored strike is frame 14.
			var ap:AnimationPlayer=a.get_meta(&"walker_player")
			var clips:Dictionary=a.get_meta(&"walker_clips")
			var span:=ap.get_animation(clips[&"Punch"]).length
			# Importers can trim the initial empty frame or preserve it.
			var strike:=clampf(1.-(10./24.)/span,0.,1.)
			phase=strike*clampf(attack/contact,0.,1.) if attack<=contact else lerpf(strike,1.,clampf((attack-contact)/(t.x+t.y+t.z-contact),0.,1.))
		pose(a,&"Punch",phase)
	elif stagger<0.94:
		pose(a,&"RecieveHit",clampf(stagger/0.94,0.,1.))
	else:
		var moving:=distance>0.0001 and distance<maxf(0.25,dt*8.0)
		# A blocked update must not flash Idle between two valid steps.
		# Hold the stance, never advance feet in place. Attacks/hits bypass this.
		var still:=0. if moving else float(a.get_meta(&"walker_still_time",1.))+dt
		a.set_meta(&"walker_still_time",still)
		var previous:StringName=a.get_meta(&"walker_clip",&"")
		var hold:=not moving and distance<=0.0001 and still<0.14 and previous in [&"Walk",&"Run"]
		var key:=previous if hold else (&"Walk" if moving else &"Idle")
		if muse and runner and moving: key=&"Run"
		# Phase never resets on clip change: Idle->Walk keeps the alternating
		# step instead of restarting on the same foot every time.
		var phase:=float(a.get_meta(&"walker_cycle",0.0))
		var player:AnimationPlayer=a.get_meta(&"walker_player")
		var clips:Dictionary=a.get_meta(&"walker_clips")
		var length:=maxf(0.001,player.get_animation(clips[key]).length)
		# Zombie10 authored cycle measured by FK: Walk ~1.14 m, Run ~1.41 m
		# (x0.91 runner scale = 1.28), heavy x1.54x0.90 = 1.58. The old
		# 1.35/1.68 strides ran the phase slow and skated the stance foot.
		var stride:=1.65 if heavy else (1.68 if runner else 1.35)
		# Muse Walk cycle measures ~1.32 m and Run ~1.39 m. The old 1.14 m
		# walk stride advanced the phase too fast and shuffled the stance foot.
		if muse: stride=1.58 if heavy else (1.39 if runner else 1.32)
		phase=fposmod(phase+(distance/stride if moving else (0. if hold else dt/length)),1.)
		a.set_meta(&"walker_cycle",phase)
		pose(a,key,phase)
		if runner and moving and not muse:
			_runner_stride(a,phase)

# Original runner overlay on the two licensed Walk takes; neither file has a Run clip.
# Relative joint offsets are applied after sampling each frame; no root movement.
static func _runner_stride(a:Node3D,phase:float)->void:
	var rig:Skeleton3D=a.get_meta(&"walker_rig")
	var swing:=cos(phase*TAU)
	_bend(rig,"Torso",13.)
	for side in [".L",".R"]:
		var f:=swing if side==".L" else -swing
		_bend(rig,"UpperLeg"+side,-19.*f)
		_bend(rig,"LowerLeg"+side,24.*maxf(0.,f))
		_bend(rig,"UpperArm"+side,17.*f)
		_bend(rig,"LowerArm"+side,-22.-7.*f)

static func _bend(rig:Skeleton3D,joint:String,deg:float)->void:
	var i:=rig.find_bone(joint)
	if i>=0:
		rig.set_bone_pose_rotation(i,(rig.get_bone_pose_rotation(i)*Quaternion(Vector3.RIGHT,deg_to_rad(deg))).normalized())

static func pose(a:Node3D,key:StringName,phase:float)->void:
	var p:AnimationPlayer=a.get_meta(&"walker_player")
	var clips:Dictionary=a.get_meta(&"walker_clips")
	if a.get_meta(&"walker_clip",&"")!=key:
		p.play(clips[key])
		p.pause()
		a.set_meta(&"walker_clip",key)
	if a.get_meta(&"muse_zombie",false):
		var length:=p.get_animation(clips[key]).length
		p.seek(minf(phase*length,length-.000001),true,true)
		if key in [&"Defeat",&"Punch",&"RecieveHit"]:
			# Keep limb action, but the native actor owns contact location and corpse fall.
			var rig:Skeleton3D=a.get_meta(&"walker_rig")
			var root:=rig.find_bone("root")
			if root>=0:
				rig.set_bone_pose_position(root,rig.get_bone_rest(root).origin)
				if key==&"Defeat":
					rig.set_bone_pose_rotation(root,rig.get_bone_rest(root).basis.get_rotation_quaternion())
					# The native actor lays prone already. Keep only a restrained limb
					# response; the full authored arm sweep would clip through the floor.
					var impact:Array=a.get_meta(&"muse_impact_rotations",[])
					for i in mini(impact.size(),rig.get_bone_count()):
						if i!=root: rig.set_bone_pose_rotation(i,impact[i].slerp(rig.get_bone_pose_rotation(i),.18))
		return
	p.seek(phase*maxf(.001,p.get_animation(clips[key]).length-.001),true,true)

static func death(a:Node3D,fall:Tween)->void:
	if not a.has_meta(&"walker_player"): return
	# Native death tween owns fall and payout; do not tip an imported rig twice.
	# Freeze manual skeleton at impact; the actor's existing tween tips the mesh.
	a.set_meta(&"walker_dead",true)
	if a.get_meta(&"muse_zombie",false):
		var rig:Skeleton3D=a.get_meta(&"walker_rig")
		var impact:Array[Quaternion]=[]
		for i in rig.get_bone_count(): impact.append(rig.get_bone_pose_rotation(i))
		a.set_meta(&"muse_impact_rotations",impact)
		pose(a,&"Defeat",0.)
		fall.tween_method(func(t:float)->void: pose(a,&"Defeat",t),0.,1.,.47)
