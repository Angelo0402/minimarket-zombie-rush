extends RefCounted

const Timeline=preload("res://zombie_attack_timeline.gd")
const HoundArt:=preload("res://dog_round_visual.gd")

static func attack_shape(kind:String)->Vector3:
	return Timeline.attack_shape(kind)

static func animate(z: Node3D, kind: String, stride: float, progress: float, recoil: float, dt: float) -> void:
	if z.has_meta("firehound"):
		var dog_phase:=progress
		if progress>=0.0:
			# Align authored jaw contact (.48) to runner timeline (.341 s).
			dog_phase=lerpf(0.,.48,progress/.341) if progress<=.341 else lerpf(.48,1.,clampf((progress-.341)/.359,0.,1.))
		HoundArt.animate(z,stride,dog_phase,recoil,dt)
		return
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
	var p:float=float(z.get_meta("anim_clock",0.0))
	p+=dt*(15.5 if kind=="runner" else 6.1 if kind=="brute" else 8.0)
	z.set_meta("anim_clock",p)
	var body:Node3D=z.get_node("Body")
	var head:Node3D=body.get_node("Head")
	var arm_l:Node3D=body.get_node("ArmL")
	var arm_r:Node3D=body.get_node("ArmR")
	var leg_l:Node3D=z.get_node("LegL")
	var leg_r:Node3D=z.get_node("LegR")
	var phase:=sin(p)
	# Keep the combat clock separate: only travel across the floor drives a step.
	var walking := false
	var gait_phase := 0.0
	if kind == "walker" and z.get_meta(&"d1_distance_gait", false):
		var here := Vector2(z.position.x, z.position.z)
		var prior: Vector2 = z.get_meta(&"d1_gait_position", here)
		z.set_meta(&"d1_gait_position", here)
		var distance := here.distance_to(prior)
		walking = progress < 0.0 and age >= 0.94 and recoil < 0.06
		if walking:
			gait_phase = float(z.get_meta(&"d1_gait_phase", 0.0))
			if stride > 0.0 and distance < maxf(0.25, dt * 8.0):
				gait_phase = fmod(gait_phase + distance * TAU / 1.35, TAU)
			z.set_meta(&"d1_gait_phase", gait_phase)
			phase = sin(gait_phase)
			# Use settled targets when blocked instead of swinging feet in place.
			if distance < 0.0001:
				stride = 0.0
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
	var trailing_leg := -leg
	if walking:
		# Shorter, delayed right step leaves the opposite shoulder carrying weight.
		trailing_leg = -sin(gait_phase - 0.24) * stride * leg_amp * 0.64
	leg_r.rotation.x=lerpf(leg_r.rotation.x,trailing_leg,blend)
