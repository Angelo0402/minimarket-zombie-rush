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
	var attack:=float(a.get_meta(&"attack",-1.0))
	var stagger:=float(a.get_meta(&"vfx_stagger_age",1.0))
	if attack>=0.0:
		var t:=Timeline.attack_shape("runner" if runner else "walker")
		pose(a,&"Punch",clampf(attack/(t.x+t.y+t.z),0.,1.))
	elif stagger<0.94:
		pose(a,&"RecieveHit",clampf(stagger/0.94,0.,1.))
	else:
		var moving:=distance>0.0001 and distance<maxf(0.25,dt*8.0)
		var key:=&"Walk" if moving else &"Idle"
		var phase:=float(a.get_meta(&"walker_cycle",0.0)) if a.get_meta(&"walker_clip",&"")==key else 0.0
		var player:AnimationPlayer=a.get_meta(&"walker_player")
		var clips:Dictionary=a.get_meta(&"walker_clips")
		var length:=maxf(0.001,player.get_animation(clips[key]).length)
		phase=fposmod(phase+(distance/(1.68 if runner else 1.35) if moving else dt/length),1.)
		a.set_meta(&"walker_cycle",phase)
		pose(a,key,phase)
		if runner and moving:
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
	p.seek(phase*maxf(.001,p.get_animation(clips[key]).length-.001),true,true)

static func death(a:Node3D,_fall:Tween)->void:
	if not a.has_meta(&"walker_player"): return
	# Native death tween owns fall and payout; do not tip an imported rig twice.
	# Freeze manual skeleton at impact; the actor's existing tween tips the mesh.
	a.set_meta(&"walker_dead",true)
