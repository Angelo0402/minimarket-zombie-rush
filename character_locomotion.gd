extends RefCounted
## Procedural walk/run for the blocky rig. Phase advances by distance
## (speed * dt), amplitude blends in/out so stopping never snaps.
## Player arms stay in aim pose (shooter): micro-sway + elbow lag only.
## Zombies get legs here; their arms/body stay in zombie_motion.gd.

static func _joint(a:Node3D,path:String)->Node3D:
	return a.get_node_or_null(path) as Node3D

static func animate(a:Node3D,amount:float,dt:float,running:bool)->void:
	var zombie:bool=bool(a.get_meta("is_zombie",false))
	var target:=clampf(amount,0.0,1.0)
	var blend:=float(a.get_meta("loco_blend",0.0))
	blend=move_toward(blend,target,dt*7.0)
	a.set_meta("loco_blend",blend)
	var speed:=3.75*target*(1.9 if running else 1.0)
	var phase:=float(a.get_meta("loco_phase",0.0))
	if blend>0.001:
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
			# Walk cycle + idle toe-tap (alternating) so the pose never freezes.
			var tap:=0.0 if zombie else 0.06*maxf(0.0,sin(float(a.get_meta("loco_idle",0.0))*1.75+(0.0 if side=="L" else PI)))*(1.0-blend)
			foot.rotation.x=(-s*0.34+maxf(0.0,cos(phase if side=="L" else phase+PI))*0.28)*amp+tap
	if zombie:
		return
	var body:=_joint(a,"Body")
	var head:=_joint(a,"Body/Head")
	var idle_phase:=float(a.get_meta("loco_idle",0.0))+dt*1.6
	var idle:=sin(idle_phase)
	a.set_meta("loco_idle",idle_phase)
	if body and Time.get_ticks_msec()>int(a.get_meta("flinch_until_ms",0)):
		var bob:=absf(cos(phase))*(0.055 if running else 0.032)*amp
		body.position.y=bob+idle*0.006*(1.0-blend)
		body.rotation.z=swing*0.055*amp
		body.rotation.y=-swing*0.09*amp
		body.rotation.x=(0.14 if running else 0.05)*amp
	if head and Time.get_ticks_msec()>int(a.get_meta("flinch_until_ms",0)):
		# Idle look-around fades out as the walk cycle takes over.
		head.rotation.y=swing*0.045*amp+0.14*sin(idle_phase*0.42)*(1.0-blend)
		head.rotation.z=-swing*0.03*amp+0.03*sin(idle_phase*0.63)*(1.0-blend)
	for side in ["L","R"]:
		var s:=swing if side=="L" else swing2
		var fore:=_joint(a,"Body/Arm"+side+"/Forearm"+side)
		if fore:
			fore.rotation.x=s*0.10*amp+idle*0.01*(1.0-blend)
		var hand:=_joint(a,"Body/Arm"+side+"/Forearm"+side+"/Hand"+side)
		if hand:
			hand.rotation.x=-s*0.06*amp
