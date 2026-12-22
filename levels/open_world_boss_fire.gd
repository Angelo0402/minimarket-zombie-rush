extends RefCounted
## Round 11 only. Combat clock, collision and damage stay owned by the real street game.
const Ball := preload("res://levels/open_world_boss_fireball.gd")
const Art := preload("res://levels/open_world_boss_fire_art.gd")
const Motion := preload("res://levels/open_world_boss_motion.gd")
const CHARGE := 0.9
const RELEASE := 0.18
const RECOVERY := 0.42
const COOLDOWN := 6.0

static func planted(a:Node3D)->bool:
	return a.get_meta(&"boss_fire_phase", &"idle") != &"idle"

static func _phase(a:Node3D,name_:StringName,age:float,length_:float)->void:
	a.set_meta(&"boss_fire_phase",name_)
	a.set_meta(&"boss_fire_age",age)
	a.set_meta(&"boss_fire_progress",clampf(age/length_,0.,1.))

static func _end_charge(a:Node3D)->void:
	if a.has_meta(&"boss_fire_fx"):
		var fx:Node3D=a.get_meta(&"boss_fire_fx")
		a.remove_meta(&"boss_fire_fx")
		if is_instance_valid(fx):
			fx.hide()
			fx.queue_free()
	if a.has_meta(&"boss_fire_target"): a.remove_meta(&"boss_fire_target")

static func _idle(a:Node3D)->void:
	_end_charge(a)
	_phase(a,&"idle",0.,1.)

static func clear(a:Node3D)->void:
	if not is_instance_valid(a): return
	_idle(a)
	Ball.clear(a)
	a.set_meta(&"boss_fire_cooldown",COOLDOWN)

static func _visible(g:Node3D,origin:Vector3,target:Vector3)->bool:
	var hit:Dictionary=g.call("nearest_contact",origin,target,true)
	return int(hit.get("kind",1))==0

static func tick(g:Node3D,a:Node3D,dt:float)->void:
	if not is_instance_valid(a) or not a.get_meta(&"street_boss",false): return
	var player:=g.get("player") as Node3D
	var lift:Variant=g.get("tower_lift")
	if a.is_queued_for_deletion() or int(a.get_meta(&"hp",0))<=0 or not is_instance_valid(player) or int(g.get("health"))<=0 or int(g.get("wave"))!=11 or not g.call("is_open_world_run") or g.call("at_tower_landing") or (is_instance_valid(lift) and lift.riding) or g.get("resetting_run") or g.get("changing_map") or g.get("chapter_transfer_active"):
		clear(a)
		return
	if dt<=0. or g.get_tree().paused: return
	Ball.tick(g,a,dt)
	# Projectile damage may synchronously reset the run.
	if a.is_queued_for_deletion() or int(g.get("health"))<=0 or g.get("resetting_run"): return
	var cd:=maxf(0.,float(a.get_meta(&"boss_fire_cooldown",0.))-dt)
	a.set_meta(&"boss_fire_cooldown",cd)
	var phase:=StringName(a.get_meta(&"boss_fire_phase",&"idle"))
	var age:=float(a.get_meta(&"boss_fire_age",0.))+dt
	if phase==&"release" or phase==&"recovery":
		if phase==&"release" and age>=RELEASE: _phase(a,&"recovery",0.,RECOVERY)
		elif phase==&"recovery" and age>=RECOVERY: _idle(a)
		else: _phase(a,phase,age,RELEASE if phase==&"release" else RECOVERY)
		return
	if phase==&"idle" and (cd>0. or a.has_meta(&"boss_fire_ball")): return
	var offset:=player.global_position-a.global_position
	var d2:=Vector2(offset.x,offset.z).length_squared()
	var eligible:=d2>=36. and d2<=196. and absf(offset.y)<2. and float(a.get_meta(&"attack",-1.))<0. and float(a.get_meta(&"recoil",0.))<=0.07 and not bool(a.get_meta(&"investigating",false))
	var target:Vector3=a.get_meta(&"boss_fire_target",player.global_position+Vector3.UP*.95)
	var hand:=Motion.hand_position(a)
	if not eligible or not _visible(g,hand,target):
		if phase==&"charge":
			_idle(a)
			a.set_meta(&"boss_fire_cooldown",1.5)
		return
	if phase==&"idle":
		a.set_meta(&"boss_fire_target",target)
		_phase(a,&"charge",0.,CHARGE)
		var fx:=Art.build()
		a.add_child(fx)
		fx.top_level=true
		fx.global_position=hand
		Art.pose(fx,"charge",0.)
		a.set_meta(&"boss_fire_fx",fx)
	elif phase==&"charge":
		a.rotation.y=atan2(target.x-a.global_position.x,target.z-a.global_position.z)
		var fx:Node3D=a.get_meta(&"boss_fire_fx")
		fx.global_position=hand
		Art.pose(fx,"charge",clampf(age/CHARGE,0.,1.))
		if age+0.000001<CHARGE:
			_phase(a,&"charge",age,CHARGE)
			return
		_end_charge(a)
		if Ball.launch(g,a,hand,target):
			_phase(a,&"release",0.,RELEASE)
			a.set_meta(&"boss_fire_cooldown",COOLDOWN)
		else:
			_idle(a)
			a.set_meta(&"boss_fire_cooldown",1.5)
