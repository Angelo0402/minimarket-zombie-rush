extends SceneTree
## Walk/run cycle: legs swing opposite, knees bend in swing only,
## body bobs, stopping blends to rest without snap.
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var hero:Node3D=g.player
	var max_knee:=0.0
	var min_knee:=0.0
	var max_bob:=0.0
	var opposite:=false
	for i in range(120):
		g.walk(hero,1.0,1.0/60.0,i>60)
		var shin:Node3D=hero.get_node("LegL/ShinL")
		max_knee=maxf(max_knee,shin.rotation.x)
		min_knee=minf(min_knee,shin.rotation.x)
		max_bob=maxf(max_bob,hero.get_node("Body").position.y)
		if hero.get_node("LegL").rotation.x*hero.get_node("LegR").rotation.x<-0.05:
			opposite=true
	var leg_before:float=hero.get_node("LegL").rotation.x
	g.walk(hero,0.0,1.0/60.0)
	var no_snap:=absf(hero.get_node("LegL").rotation.x-leg_before)<0.2
	for i in range(90):
		g.walk(hero,0.0,1.0/60.0)
	var rested:=absf(hero.get_node("LegL").rotation.x)<0.05 and absf(hero.get_node("LegL/ShinL").rotation.x)<0.05
	# Idle pose -> anim: head look-around and toe-tap keep moving at rest.
	var head_min:=999.0
	var head_max:=-999.0
	var foot_max:=0.0
	var breath_min:=999.0
	var breath_max:=-999.0
	var headx_min:=999.0
	var headx_max:=-999.0
	for i in range(240):
		g.walk(hero,0.0,1.0/60.0)
		head_min=minf(head_min,hero.get_node("Body/Head").rotation.y)
		head_max=maxf(head_max,hero.get_node("Body/Head").rotation.y)
		foot_max=maxf(foot_max,hero.get_node("LegL/ShinL/FootL").rotation.x)
		breath_min=minf(breath_min,hero.get_node("Body").position.y)
		breath_max=maxf(breath_max,hero.get_node("Body").position.y)
		headx_min=minf(headx_min,hero.get_node("Body/Head").rotation.x)
		headx_max=maxf(headx_max,hero.get_node("Body/Head").rotation.x)
	var idle_alive:=(head_max-head_min)>0.08 and foot_max>0.02
	# Idle breathing: torso rises/falls and head pitches with a lag, not frozen.
	var breathing:=(breath_max-breath_min)>0.004 and (headx_max-headx_min)>0.01
	# Run: arms swing opposite (aim pose kept, small), weight shifts sideways,
	# torso leans INTO the run (player faces -Z, so rotation.x negative).
	var arm_opposite:=false
	var shift_min:=999.0
	var shift_max:=-999.0
	var lean_min:=999.0
	var elbow_min:=999.0
	var elbow_max:=-999.0
	for i in range(180):
		g.walk(hero,1.0,1.0/60.0,true)
		if i<60:
			continue
		if hero.get_node("Body/ArmL").rotation.x*hero.get_node("Body/ArmR").rotation.x<-0.001:
			arm_opposite=true
		shift_min=minf(shift_min,hero.get_node("Body").position.x)
		shift_max=maxf(shift_max,hero.get_node("Body").position.x)
		lean_min=minf(lean_min,hero.get_node("Body").rotation.x)
		elbow_min=minf(elbow_min,hero.get_node("Body/ArmL/ForearmL").rotation.x)
		elbow_max=maxf(elbow_max,hero.get_node("Body/ArmL/ForearmL").rotation.x)
	var organic_run:=arm_opposite and (shift_max-shift_min)>0.02 and lean_min<-0.02 and (elbow_max-elbow_min)>0.08
	# Smooth knee arc: tiny-dt velocity must not jump (old maxf kink jumped ~23/s).
	hero.set_meta("loco_blend",1.0)
	hero.set_meta("loco_phase",4.4)
	var shin_node:Node3D=hero.get_node("LegL/ShinL")
	g.walk(hero,1.0,0.0005,true)
	var prev_shin:=shin_node.rotation.x
	var prev_vel:=0.0
	var max_vel_jump:=0.0
	for i in range(400):
		g.walk(hero,1.0,0.0005,true)
		var vel:=(shin_node.rotation.x-prev_shin)/0.0005
		if i>0:
			max_vel_jump=maxf(max_vel_jump,absf(vel-prev_vel))
		prev_shin=shin_node.rotation.x
		prev_vel=vel
	var smooth_knee:=max_vel_jump<3.0
	# Flinch protected: locomotion must not overwrite body/head/arm chain.
	hero.set_meta("flinch_until_ms",Time.get_ticks_msec()+100000)
	hero.get_node("Body").rotation=Vector3(0.31,0.0,0.22)
	hero.get_node("Body/Head").rotation=Vector3(-0.27,0.0,0.18)
	hero.get_node("Body/ArmL").rotation.x=-0.61
	hero.get_node("Body/ArmL/ForearmL").rotation.x=0.44
	hero.get_node("Body/ArmR/ForearmR/HandR").rotation.x=-0.33
	g.walk(hero,1.0,1.0/60.0,true)
	var flinch_safe:=is_equal_approx(hero.get_node("Body").rotation.x,0.31) and is_equal_approx(hero.get_node("Body/Head").rotation.x,-0.27) and is_equal_approx(hero.get_node("Body/ArmL").rotation.x,-0.61) and is_equal_approx(hero.get_node("Body/ArmL/ForearmL").rotation.x,0.44) and is_equal_approx(hero.get_node("Body/ArmR/ForearmR/HandR").rotation.x,-0.33)
	hero.set_meta("flinch_until_ms",0)
	var ok:=opposite and max_knee>0.4 and min_knee>=-0.001 and max_bob>0.02 and no_snap and rested and idle_alive and breathing and organic_run and smooth_knee and flinch_safe
	print("LOCOMOTION opposite=",opposite," knee=",min_knee,"..",max_knee," bob=",max_bob," no_snap=",no_snap," rested=",rested," idle_alive=",idle_alive," head_range=",head_max-head_min," foot_tap=",foot_max," breathing=",breathing," breath_range=",breath_max-breath_min," organic_run=",organic_run," arm_opposite=",arm_opposite," shift_range=",shift_max-shift_min," lean_min=",lean_min," elbow_range=",elbow_max-elbow_min," smooth_knee=",smooth_knee," vel_jump=",max_vel_jump," flinch_safe=",flinch_safe)
	quit(0 if ok else 1)
