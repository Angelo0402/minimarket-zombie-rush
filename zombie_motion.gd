extends RefCounted

const Timeline=preload("res://zombie_attack_timeline.gd")
const FOREMAN_CYCLE_METRES:=0.98

static func attack_shape(kind:String)->Vector3:
	return Timeline.attack_shape(kind)

static func animate(z: Node3D, kind: String, stride: float, progress: float, recoil: float, dt: float) -> void:
	var foreman:=bool(z.get_meta(&"d1_boss",false)) and kind=="brute"
	var native_polish:=kind in ["walker","runner","brute"] and not foreman and not bool(z.get_meta(&"roof_boss",false)) and not z.has_node("QuaterniusZombieVisual") and not z.has_meta(&"entry_elapsed") and not z.has_meta(&"window_breach_progress")
	var native_distance:=0.0
	if native_polish and dt>0.0:
		var before:Vector3=z.get_meta(&"native_gait_position",z.position)
		z.set_meta(&"native_gait_position",z.position)
		var delta:=z.position-before
		var actual:=Vector2(delta.x,delta.z).length()
		if actual<0.65 and stride>0.001:
			native_distance=actual
		if not bool(z.get_meta(&"wave_visual_only",false)) and native_distance<=0.0001:
			stride=0.0
	var foreman_step:=0.0
	if foreman:
		var previous:Vector3=z.get_meta(&"foreman_last_pose_position",z.position)
		var delta:=z.position-previous
		z.set_meta(&"foreman_last_pose_position",z.position)
		foreman_step=Vector2(delta.x,delta.z).length()
		if foreman_step>0.42:
			foreman_step=0.0
		z.set_meta(&"foreman_ground_distance",float(z.get_meta(&"foreman_ground_distance",0.0))+foreman_step)
		# Root speed/contact logic remains authoritative; stop or obstruction
		# plants this gait even when movement was requested.
		stride=minf(stride,clampf(foreman_step/maxf(dt*0.78,0.0001),0.0,1.0))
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
	if native_polish:
		var cycle:=1.12 if kind=="runner" else (0.96 if kind=="brute" else 0.94)
		p+=native_distance*TAU/cycle
	else:
		p+=foreman_step*TAU/FOREMAN_CYCLE_METRES if foreman else dt*(15.5 if kind=="runner" else 6.1 if kind=="brute" else 8.0)
	z.set_meta("anim_clock",p)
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
	var foreman_right:=-leg
	if native_polish:
		var lag:=sin(p+PI*0.84)
		foreman_right=lag*stride*leg_amp*0.89
		left=arm_base+lag*stride*arm_amp*0.92
		right=arm_base+phase*stride*arm_amp*0.78
		sway=sin(p+0.19)*stride*(0.12 if brute else 0.10)
		twist=sin(p-0.16)*stride*(0.16 if brute else 0.10)
		rise=absf(sin(p+0.13))*stride*(0.065 if run else 0.038)
	if foreman:
		# Short forward brace and a lopsided, deliberate weight transfer.
		var lag:=sin(p+PI*0.86)
		leg=phase*stride*(0.32 if phase>0.0 else 0.24)
		foreman_right=lag*stride*(0.29 if lag>0.0 else 0.22)
		left=-0.54+lag*stride*0.28
		right=-0.37+phase*stride*0.24
		tilt=0.15*stride
		sway=phase*stride*0.085
		twist=lag*stride*0.13
		rise=(0.035*absf(phase)+0.025*sin(2.0*p))*stride
	if progress>=0.0:
		var spans:=attack_shape(kind)
		var wind:=smoothstep(0.0,spans.x,progress)
		var strike:=smoothstep(spans.x,spans.x+spans.y,progress)
		if native_polish:
			var markers:=Timeline.timing(kind)
			var contact:=float(markers.x+markers.w)/Timeline.TICKS_PER_SECOND
			strike=smoothstep(spans.x,contact,progress)
			foreman_right*=0.15
		var recover:=smoothstep(spans.x+spans.y,spans.x+spans.y+spans.z,progress)
		leg*=0.15
		sway*=0.22
		if foreman:
			# The Foreman plants first, then raises the heavy right shoulder
			# into a delayed overhead strike before settling. Pose only.
			var brace:=smoothstep(0.0,spans.x*0.43,progress)
			var shoulder:=smoothstep(spans.x*0.18,spans.x,progress)
			left=lerpf(lerpf(-0.54,-1.58,brace),-0.82,strike)
			right=lerpf(lerpf(-0.37,-2.89,shoulder),-0.33,strike)
			tilt=lerpf(-0.32*shoulder,0.50,strike)*(1.0-recover)
			twist=lerpf(0.30*brace,-0.31,strike)*(1.0-recover)
			sway=-0.07*brace*(1.0-recover)
			rise=0.085*shoulder*(1.0-strike)-0.025*strike*(1.0-recover)
			lean=0.18*strike*(1.0-recover)
			leg=-0.12*brace*(1.0-recover)
			foreman_right=0.15*brace*(1.0-recover)
		elif brute:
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
		left=lerpf(left,-0.54 if foreman else arm_base,recover)
		right=lerpf(right,-0.37 if foreman else arm_base,recover)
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
	leg_r.rotation.x=lerpf(leg_r.rotation.x,foreman_right if foreman or native_polish else -leg,blend)
