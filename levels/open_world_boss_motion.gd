extends RefCounted

const Timeline := preload("res://zombie_attack_timeline.gd")

# Manual posing: no independent animation clock can run while the street is suspended.
static func tick(a:Node3D,dt:float)->void:
	if not a.has_meta(&"boss_player"): return
	var here:=Vector2(a.position.x,a.position.z)
	var prev:Vector2=a.get_meta(&"boss_last_position",here)
	var distance:=here.distance_to(prev)
	a.set_meta(&"boss_last_position",here)
	if _fire_pose(a): return
	var attack:=float(a.get_meta(&"attack",-1.0))
	var stagger:=float(a.get_meta(&"vfx_stagger_age",1.0))
	if attack>=0.0:
		var t:=Timeline.attack_shape("brute")
		pose(a,&"Punch",clampf(attack/(t.x+t.y+t.z),0.,1.))
	elif stagger<0.94:
		pose(a,&"RecieveHit",clampf(stagger/0.94,0.,1.))
	else:
		var moving:=distance>0.00005
		var key:=&"Walk" if moving else &"Idle"
		var phase:=float(a.get_meta(&"boss_cycle",0.0)) if a.get_meta(&"boss_clip",&"")==key else 0.0
		var player:AnimationPlayer=a.get_meta(&"boss_player")
		var clips:Dictionary=a.get_meta(&"boss_clips")
		var length:=maxf(0.001,player.get_animation(clips[key]).length)
		phase=fposmod(phase+(distance/1.65 if moving else dt/length),1.)
		a.set_meta(&"boss_cycle",phase)
		pose(a,key,phase)

# Pose progression is supplied by combat authority, including pause and cancellation.
static func _fire_pose(a:Node3D)->bool:
	var state:=String(a.get_meta(&"boss_fire_phase","idle"))
	if state not in ["charge","release","recovery"]: return false
	var t:=clampf(float(a.get_meta(&"boss_fire_progress",0.0)),0.,1.)
	var clips:Dictionary=a.get_meta(&"boss_clips")
	if state=="charge":
		if not clips.has(&"FireCharge"):
			var p:AnimationPlayer=a.get_meta(&"boss_player")
			clips[&"FireCharge"]=clips[&"Punch"]
			for anim in p.get_animation_list():
				if String(anim).ends_with("Scream"):
					clips[&"FireCharge"]=anim
					break
		pose(a,&"FireCharge",lerpf(.04,.52,minf(t/.72,1.)))
		# Ease the roar into the authored throw windup before the ball leaves the palm.
		if t>.72:
			var rig:Skeleton3D=a.get_meta(&"boss_rig")
			var from:Array[Transform3D]=[]
			for i in rig.get_bone_count(): from.append(rig.get_bone_pose(i))
			pose(a,&"Punch",.24)
			var weight:=smoothstep(.72,1.,t)
			for i in rig.get_bone_count():
				rig.set_bone_pose(i,from[i].interpolate_with(rig.get_bone_pose(i),weight))
	elif state=="release":
		pose(a,&"Punch",lerpf(.24,.59,t))
	else:
		pose(a,&"Punch",lerpf(.59,.995,t))
	return true

static func hand_position(a:Node3D)->Vector3:
	var rig:=a.get_meta(&"boss_rig",null) as Skeleton3D if a.has_meta(&"boss_rig") else null
	if rig!=null:
		var idx:=int(a.get_meta(&"boss_fire_hand",-2))
		if idx==-2:
			idx=-1
			for i in rig.get_bone_count():
				if String(rig.get_bone_name(i)).to_lower().replace("_","").ends_with("righthand"):
					idx=i
					break
			a.set_meta(&"boss_fire_hand",idx)
		if idx>=0: return rig.to_global(rig.get_bone_global_pose(idx).origin)
	return a.to_global(Vector3(.38,1.25,0.))

static func pose(a:Node3D,key:StringName,phase:float)->void:
	var p:AnimationPlayer=a.get_meta(&"boss_player")
	var clips:Dictionary=a.get_meta(&"boss_clips")
	if a.get_meta(&"boss_clip",&"")!=key:
		p.play(clips[key])
		p.pause()
		a.set_meta(&"boss_clip",key)
	p.seek(phase*maxf(.001,p.get_animation(clips[key]).length-.001),true,true)

static func death(a:Node3D,fall:Tween)->void:
	if not a.has_meta(&"boss_player"): return
	# The Brute Death clip lowers its hips 0.93m before model scaling.
	# Hold its last manual pose and let the native fall tip the whole body once.
	var clips:Dictionary=a.get_meta(&"boss_clips")
	if String(clips[&"Defeat"]).ends_with("Death"): return
	pose(a,&"Defeat",0.)
	# Runs in parallel with the existing native .47s fall, never delays its payout.
	fall.tween_method(func(t:float)->void: pose(a,&"Defeat",t),0.,1.,.47)
