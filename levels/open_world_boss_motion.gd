extends RefCounted

const Timeline := preload("res://zombie_attack_timeline.gd")

# Manual posing: no independent animation clock can run while the street is suspended.
static func tick(a:Node3D,dt:float)->void:
	if not a.has_meta(&"boss_player"): return
	var here:=Vector2(a.position.x,a.position.z)
	var prev:Vector2=a.get_meta(&"boss_last_position",here)
	var distance:=here.distance_to(prev)
	a.set_meta(&"boss_last_position",here)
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
