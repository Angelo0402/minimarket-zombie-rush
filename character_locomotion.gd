extends RefCounted
## Procedural walk/run for the blocky rig. Phase advances by distance
## (speed * dt), amplitude blends in/out so stopping never snaps.
## Player arms stay in aim pose (shooter): micro-sway + elbow lag only.
## Zombies get legs here; their arms/body stay in zombie_motion.gd.
##
## Directional locomotion (bloque3): move_local is the real displacement
## in facing space (x = strafe right+, y = back+ / forward- , matching
## movement_input). Legs swing along the travel direction instead of
## always forward: strafe swings sideways (rotation.z, hips open, lean
## into the strafe), backpedal inverts the sagittal cycle and knee
## timing and leans back. Default (0,-1) = legacy forward walk.

static func _joint(a:Node3D,path:String)->Node3D:
	return a.get_node_or_null(path) as Node3D

static func animate(a:Node3D,amount:float,dt:float,running:bool,distance_delta:float=-1.0,move_local:Vector2=Vector2(0,-1))->void:
	var zombie:bool=bool(a.get_meta("is_zombie",false))
	var target:=clampf(amount,0.0,1.0)
	# Real moved distance wins: pushing a wall (delta 0) stops the legs,
	# dash/boost distance speeds the phase. -1 keeps the legacy estimate.
	if distance_delta>=0.0 and distance_delta<0.0001:
		target=0.0
	var blend:=float(a.get_meta("loco_blend",0.0))
	blend=move_toward(blend,target,dt*7.0)
	a.set_meta("loco_blend",blend)
	# Smooth travel direction so a direction change turns the gait
	# instead of snapping legs from forward swing to strafe swing.
	var dir:Vector2=a.get_meta("loco_dir",Vector2(0,-1))
	if target>0.001 and move_local.length_squared()>0.0001:
		dir=dir.lerp(move_local.normalized(),minf(1.0,dt*10.0))
		if dir.length_squared()>0.0001:
			dir=dir.normalized()
	a.set_meta("loco_dir",dir)
	var fwd:=clampf(-dir.y,-1.0,1.0) # 1 forward, -1 backpedal
	var side:=clampf(dir.x,-1.0,1.0) # 1 strafe right
	a.set_meta("loco_fwd",fwd)
	a.set_meta("loco_side",side)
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
	for side_name in ["L","R"]:
		var s:=swing if side_name=="L" else swing2
		var ph:=phase if side_name=="L" else phase+PI
		var leg:=_joint(a,"Leg"+side_name)
		if leg:
			# Sagittal swing scales with fwd (backpedal inverts it);
			# strafe adds a sideways swing on the same phase.
			leg.rotation.x=s*0.62*amp*fwd
			leg.rotation.z=s*0.48*amp*side
		var shin:=_joint(a,"Leg"+side_name+"/Shin"+side_name)
		if shin:
			# Knee bends only during swing-through, never backward.
			# Backpedal flips the bend half-cycle; pure strafe keeps a
			# small shuffle bend.
			var bend:=maxf(0.0,-cos(ph)*fwd)+maxf(0.0,-cos(ph))*absf(side)*0.35
			shin.rotation.x=bend*(1.05 if running else 0.72)*amp
		var foot:=_joint(a,"Leg"+side_name+"/Shin"+side_name+"/Foot"+side_name)
		if foot:
			foot.rotation.x=(-s*0.34*fwd+maxf(0.0,cos(ph)*fwd)*0.28)*amp
			foot.rotation.z=-s*0.22*amp*side
	if zombie:
		return
	var body:=_joint(a,"Body")
	var head:=_joint(a,"Body/Head")
	var idle:=sin(float(a.get_meta("loco_idle",0.0))+dt*1.6)
	a.set_meta("loco_idle",float(a.get_meta("loco_idle",0.0))+dt*1.6)
	if body and Time.get_ticks_msec()>int(a.get_meta("flinch_until_ms",0)):
		var bob:=absf(cos(phase))*(0.055 if running else 0.032)*amp
		body.position.y=bob+idle*0.006*(1.0-blend)
		# Lean into the strafe, hips open toward travel, lean back
		# when backpedaling instead of pitching forward.
		body.rotation.z=swing*0.055*amp-side*0.11*amp
		body.rotation.y=-swing*0.09*amp+side*0.20*amp
		body.rotation.x=(0.14 if running else 0.05)*amp*fwd
	if head:
		# Head counter-yaws against the strafe hip-open so aim stays put.
		head.rotation.y=swing*0.045*amp-side*0.14*amp
		head.rotation.z=-swing*0.03*amp+side*0.05*amp
	for side_name in ["L","R"]:
		var s:=swing if side_name=="L" else swing2
		var fore:=_joint(a,"Body/Arm"+side_name+"/Forearm"+side_name)
		if fore:
			fore.rotation.x=s*0.10*amp*fwd+idle*0.01*(1.0-blend)
		var hand:=_joint(a,"Body/Arm"+side_name+"/Forearm"+side_name+"/Hand"+side_name)
		if hand:
			hand.rotation.x=-s*0.06*amp*fwd
