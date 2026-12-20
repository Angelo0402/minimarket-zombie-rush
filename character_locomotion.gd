extends RefCounted
## Procedural walk/run for the blocky rig. Phase advances by distance
## (speed * dt), amplitude blends in/out so stopping never snaps.
## Player arms stay in aim pose (shooter): micro-sway + elbow lag only.
## Zombies get legs here; their arms/body stay in zombie_motion.gd.

static func _joint(a:Node3D,path:String)->Node3D:
	return a.get_node_or_null(path) as Node3D

static func animate(a:Node3D,amount:float,dt:float,running:bool,distance_delta:float=-1.0)->void:
	var zombie:bool=bool(a.get_meta("is_zombie",false))
	var target:=clampf(amount,0.0,1.0)
	# Real moved distance wins: pushing a wall (delta 0) stops the legs,
	# dash/boost distance speeds the phase. -1 keeps the legacy estimate.
	if distance_delta>=0.0 and distance_delta<0.0001:
		target=0.0
	var blend:=float(a.get_meta("loco_blend",0.0))
	blend=move_toward(blend,target,dt*7.0)
	a.set_meta("loco_blend",blend)
	var phase:=float(a.get_meta("loco_phase",0.0))
	if distance_delta>=0.0:
		phase+=distance_delta/0.62*PI*0.5*(1.25 if running else 1.0)
	elif blend>0.001:
		var speed:=3.75*target*(1.9 if running else 1.0)
		phase+=speed*dt/0.62*PI*0.5*(1.25 if running else 1.0)
	a.set_meta("loco_phase",phase)
	var amp:=blend*(1.0 if running else 0.72)
	var swing:=sin(phase)
	var swing2:=sin(phase+PI)
	for side in ["L","R"]:
		var s:=swing if side=="L" else swing2
		var leg:=_joint(a,"Leg"+side)
		if leg:
			leg.rotation.x=s*0.62*amp
		var shin:=_joint(a,"Leg"+side+"/Shin"+side)
		if shin:
			# Knee bends only during swing-through, never backward.
			shin.rotation.x=maxf(0.0,-cos(phase if side=="L" else phase+PI))*(1.05 if running else 0.72)*amp
		var foot:=_joint(a,"Leg"+side+"/Shin"+side+"/Foot"+side)
		if foot:
			foot.rotation.x=(-s*0.34+maxf(0.0,cos(phase if side=="L" else phase+PI))*0.28)*amp
	if zombie:
		return
	var body:=_joint(a,"Body")
	var head:=_joint(a,"Body/Head")
	var idle:=sin(float(a.get_meta("loco_idle",0.0))+dt*1.6)
	a.set_meta("loco_idle",float(a.get_meta("loco_idle",0.0))+dt*1.6)
	if body and Time.get_ticks_msec()>int(a.get_meta("flinch_until_ms",0)):
		var bob:=absf(cos(phase))*(0.055 if running else 0.032)*amp
		body.position.y=bob+idle*0.006*(1.0-blend)
		body.rotation.z=swing*0.055*amp
		body.rotation.y=-swing*0.09*amp
		body.rotation.x=(0.14 if running else 0.05)*amp
	if head:
		head.rotation.y=swing*0.045*amp
		head.rotation.z=-swing*0.03*amp
	for side in ["L","R"]:
		var s:=swing if side=="L" else swing2
		var fore:=_joint(a,"Body/Arm"+side+"/Forearm"+side)
		if fore:
			fore.rotation.x=s*0.10*amp+idle*0.01*(1.0-blend)
		var hand:=_joint(a,"Body/Arm"+side+"/Forearm"+side+"/Hand"+side)
		if hand:
			hand.rotation.x=-s*0.06*amp
