extends RefCounted

const Timeline=preload("res://zombie_attack_timeline.gd")

static func attack_shape(kind:String)->Vector3:
	return Timeline.attack_shape(kind)

static func animate(z: Node3D, kind: String, stride: float, progress: float, recoil: float, dt: float) -> void:
	if kind=="boss": kind="brute" # boss reuses brute pose/timing, bigger scale
	# Preview-approved 0.94 s recovery changes pose only, never the collision root,
	# locomotion, attack timing, damage, or the gameplay recoil state.
	var age:=float(z.get_meta("vfx_stagger_age",1.0))+dt
	z.set_meta("vfx_stagger_age",minf(age,1.0))
	z.set_meta("combat_pose",Timeline.pose_state(kind,progress,stride,age))
	var stumble_fraction:=clampf(age/0.94,0.0,1.0)
	var kick:=0.77*pow(1.0-stumble_fraction,0.73)
	if kind=="brute":
		kick*=0.72
	if progress>=0.0:
		kick*=0.36
	var stumble:=sin(stumble_fraction*PI) if kick>0.0 else 0.0
	if kick>0.03 and progress<0.0:
		stride=minf(stride,0.08+0.36*stumble)
	recoil=maxf(recoil,kick)
	# Clock follows real speed (bloque3): stride is actual/nominal speed
	# from main, so a recoil-slowed, blocked or investigating zombie
	# shambles slower instead of foot-sliding at full cadence. Attack
	# plants the feet (slow clock), idle keeps a faint sway floor.
	var base_rate:=19.0 if kind=="dog" else 15.5 if kind=="runner" else 6.1 if kind=="brute" else 8.0
	var clock_factor:=0.25 if progress>=0.0 else 0.12+0.88*clampf(stride,0.0,1.0)
	clock_factor*=1.0-0.5*clampf(recoil,0.0,1.0)
	var clock_rate:=base_rate*clock_factor
	z.set_meta("anim_clock_rate",clock_rate)
	var p:float=float(z.get_meta("anim_clock",0.0))
	p+=dt*clock_rate
	z.set_meta("anim_clock",p)
	if kind=="dog":
		if bool(z.get_meta("is_glb",false)):
			_animate_glb(z,kind,stride,progress,recoil,dt) # hellhound GLB Run clip
		else:
			_animate_dog(z,stride,progress,recoil,p) # fallback procedural
		return
	if not z.has_node("LegL"):
		_animate_glb(z,kind,stride,progress,recoil,dt)
		return
	var body:Node3D=z.get_node("Body")
	var head:Node3D=body.get_node("Head")
	var arm_l:Node3D=body.get_node("ArmL")
	var arm_r:Node3D=body.get_node("ArmR")
	var leg_l:Node3D=z.get_node("LegL")
	var leg_r:Node3D=z.get_node("LegR")
	var phase:=sin(p)
	var run:=kind=="runner"
	var brute:=kind=="brute"
	var arm_base: float=-0.56 if run else -0.32 if brute else -0.96
	var arm_amp: float=0.80 if run else 0.30 if brute else 0.28
	var leg_amp: float=0.85 if run else 0.39 if brute else 0.50
	var leg:=phase*stride*leg_amp
	var left:=arm_base+phase*stride*arm_amp
	var right:=arm_base-phase*stride*arm_amp
	var tilt:=stride*(0.24 if run else 0.09 if brute else 0.13)
	var sway:=phase*stride*(0.075 if run else 0.10 if brute else 0.17)
	var twist:=phase*stride*(0.12 if run else 0.21 if brute else 0.11)
	var rise:=absf(phase)*stride*(0.13 if run else 0.07 if brute else 0.045)+sin(p*0.22)*0.018
	var lean:=0.0
	if progress>=0.0:
		var spans:=attack_shape(kind)
		var wind:=smoothstep(0.0,spans.x,progress)
		var strike:=smoothstep(spans.x,spans.x+spans.y,progress)
		var recover:=smoothstep(spans.x+spans.y,spans.x+spans.y+spans.z,progress)
		leg*=0.15
		sway*=0.22
		if brute:
			# Both hands go up, hold over the head, then hammer down.
			left=lerpf(lerpf(-0.38,-2.87,wind),-0.70,strike)
			right=lerpf(lerpf(-0.30,-2.67,wind),-0.58,strike)
			tilt=lerpf(-0.28*wind,0.52,strike)*(1.0-recover)
			rise=0.13*wind*(1.0-strike)
			lean=0.21*strike*(1.0-recover)
		elif run:
			left=lerpf(0.85*wind,-1.50,strike)
			right=lerpf(-0.12,-1.62,strike)
			tilt=0.47*strike*(1.0-recover)-0.12*wind*(1.0-strike)
			lean=0.27*strike*(1.0-recover)
			leg=0.31*wind*(1.0-recover)
		else:
			left=-0.80-0.34*wind
			right=lerpf(0.24*wind,-1.77,strike)
			tilt=0.25*strike*(1.0-recover)
			twist=0.26*(wind-strike)
			lean=0.12*strike*(1.0-recover)
		left=lerpf(left,arm_base,recover)
		right=lerpf(right,arm_base,recover)
	var blend:=minf(1.0,dt*(19.0 if progress>=0.0 else 13.0))
	var direction: Vector2=z.get_meta("impact_direction",Vector2(0,-1))
	var side:=direction.x*recoil
	var back:=direction.y*recoil
	# Twist the articulated pose rather than moving the collision volume into props.
	blend=maxf(blend,minf(dt*29.0,1.0)) if recoil>0.07 else blend
	body.position.x=lerpf(body.position.x,side*0.26+direction.x*stumble*0.16,blend)
	body.position.y=lerpf(body.position.y,rise-recoil*0.17,blend)
	body.position.z=lerpf(body.position.z,lean+back*0.34,blend)
	body.rotation=body.rotation.lerp(Vector3(tilt+back*1.35,twist+side*0.66,sway-side*1.12),blend)
	# Preview: one short, late head follow-through on the existing damage-driven age.
	# No new timeline, new damage, flash, camera motion, nor attack/collision changes.
	var hit_follow:=0.0
	if age>0.0 and age<0.24 and progress<0.0:
		hit_follow=smoothstep(0.0,0.053,age)*(1.0-smoothstep(0.053,0.24,age))
		if brute:
			hit_follow*=0.62
	head.rotation=head.rotation.lerp(Vector3(-tilt*0.59+back*0.43+direction.y*hit_follow*0.47,sin(p*0.49)*0.17+side*1.05,-sway*0.37-side*0.48-direction.x*hit_follow*0.39),blend)
	arm_l.rotation.x=lerpf(arm_l.rotation.x,left+recoil*0.78-side*0.80,blend)
	arm_r.rotation.x=lerpf(arm_r.rotation.x,right+recoil*0.78+side*0.80,blend)
	arm_l.rotation.z=lerpf(arm_l.rotation.z,-0.22 if brute else -0.10,blend)
	arm_r.rotation.z=lerpf(arm_r.rotation.z,0.22 if brute else 0.10,blend)
	leg_l.rotation.x=lerpf(leg_l.rotation.x,leg,blend)
	leg_r.rotation.x=lerpf(leg_r.rotation.x,-leg,blend)
	# Knee/elbow/ankle follow-through: bends only in swing, lag on arms.
	for sfx in ["L","R"]:
		var ph:=p if sfx=="L" else p+PI
		var shin:Node3D=z.get_node_or_null("Leg"+sfx+"/Shin"+sfx)
		if shin:
			var knee:=maxf(0.0,-cos(ph))*stride*(1.0 if run else 0.55 if brute else 0.68)
			if progress>=0.0: knee*=0.25
			shin.rotation.x=lerpf(shin.rotation.x,knee,blend)
		var foot:Node3D=z.get_node_or_null("Leg"+sfx+"/Shin"+sfx+"/Foot"+sfx)
		if foot:
			foot.rotation.x=lerpf(foot.rotation.x,-sin(ph)*stride*0.30,blend)
		var fore:Node3D=body.get_node_or_null("Arm"+sfx+"/Forearm"+sfx)
		if fore:
			var elbow:=-0.35-stride*0.30+sin(ph-0.7)*stride*0.22
			if progress>=0.0: elbow=-0.55+0.45*smoothstep(0.0,0.5,progress)
			fore.rotation.x=lerpf(fore.rotation.x,elbow,blend)

## GLB zombies have no LegL/Body/Head driver nodes: the model root ("Body")
## carries the flinch lean and the AnimationPlayer speed follows the real
## stride/recoil, so a hit visibly staggers instead of shambing through it.
static func _animate_glb(z: Node3D, kind: String, stride: float, progress: float, recoil: float, dt: float) -> void:
	var body:=z.get_node_or_null("Body") as Node3D
	if body==null:
		return
	var ap:=(z.get_meta("glb_anim_player") if z.has_meta("glb_anim_player") else null) as AnimationPlayer
	if not is_instance_valid(ap):
		ap=body.find_child("AnimationPlayer",true,false) as AnimationPlayer
		z.set_meta("glb_anim_player",ap)
	if bool(z.get_meta("collapsed",false)):
		if ap:
			ap.speed_scale=0.0
		z.set_meta("glb_anim_speed",0.0)
		return
	var base_pos:Vector3=z.get_meta("glb_base_pos",body.position)
	z.set_meta("glb_base_pos",base_pos)
	var direction: Vector2=z.get_meta("impact_direction",Vector2(0,-1))
	var side:=direction.x*recoil
	var back:=direction.y*recoil
	var attack_lean:=0.0
	if progress>=0.0:
		var spans:=attack_shape(kind)
		var wind:=smoothstep(0.0,spans.x,progress)
		var strike:=smoothstep(spans.x,spans.x+spans.y,progress)
		var recover:=smoothstep(spans.x+spans.y,spans.x+spans.y+spans.z,progress)
		# Windup rocks back, strike lunges forward (mirrors blocky tilt).
		attack_lean=-0.14*wind*(1.0-strike)+(0.38 if kind=="dog" else 0.30 if kind=="brute" else 0.20)*strike*(1.0-recover)
	var blend:=minf(1.0,dt*(19.0 if progress>=0.0 else 13.0))
	if recoil>0.07:
		blend=maxf(blend,minf(dt*29.0,1.0))
	body.rotation=body.rotation.lerp(Vector3(back*0.85+attack_lean,side*0.35,-side*0.75),blend)
	body.position=body.position.lerp(base_pos+Vector3(side*0.22,-recoil*0.10,back*0.28+attack_lean*0.35),blend)
	z.set_meta("glb_lean",body.rotation.x)
	if ap:
		var base_speed:=1.05 if kind=="dog" else 1.7 if kind=="runner" else 0.85 if kind=="brute" else 1.15
		var stride_factor:=0.55 if progress>=0.0 else clampf(stride,0.0,1.0)
		# Same speed law as the blocky clock: stopped = faint sway only,
		# no 30% in-place foot slide.
		var speed:=base_speed*(0.12+0.88*stride_factor)
		if recoil>0.07:
			speed*=1.0-0.55*clampf(recoil,0.0,1.0)
		ap.speed_scale=speed
		z.set_meta("glb_anim_speed",speed)

static func _animate_dog(z: Node3D, stride: float, progress: float, recoil: float, p: float) -> void:
	# Gallop: front pair vs back pair, body bob/pitch, head lunge on strike.
	var body:Node3D=z.get_node_or_null("Body")
	if body==null: return
	var s:=clampf(stride,0.0,1.0)
	var lunge:=0.0
	if progress>=0.0:
		var spans:=attack_shape("dog")
		lunge=smoothstep(0.0,spans.x,progress)*(1.0-smoothstep(spans.x+spans.y,spans.x+spans.y+spans.z,progress))
	body.position.y=absf(sin(p))*0.07*s+lunge*0.10-recoil*0.05
	body.position.z=lunge*0.22-recoil*0.18
	body.rotation.x=sin(p)*0.10*s-lunge*0.28+recoil*0.35
	var head:Node3D=body.get_node_or_null("Head")
	if head: head.rotation.x=-0.12*s-lunge*0.35+sin(p*0.5)*0.05
	var tail:Node3D=body.get_node_or_null("Tail")
	if tail: tail.rotation.y=sin(p*1.7)*0.45
	for pair in [["LegFL",0.0],["LegFR",0.35],["LegBL",PI],["LegBR",PI+0.35]]:
		var leg:Node3D=z.get_node_or_null(pair[0])
		if leg: leg.rotation.x=sin(p+float(pair[1]))*0.85*s-lunge*0.5
