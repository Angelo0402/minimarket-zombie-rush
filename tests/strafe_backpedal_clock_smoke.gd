extends SceneTree
## Bloque3 gameplay: strafe/backpedal gait direction, directional speed
## factors, and zombie anim clock tied to real stride speed.
const Motion=preload("res://zombie_motion.gd")

func _initialize()->void:
	call_deferred("run")

func reset_gait(hero:Node3D,dir:Vector2,phase:float)->void:
	hero.set_meta("loco_dir",dir)
	hero.set_meta("loco_blend",1.0)
	hero.set_meta("loco_phase",phase)

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var hero:Node3D=g.player
	var checks:={}
	# Strafe right: sideways leg swing, opposite legs, no forward swing,
	# hips open + lean into the strafe.
	reset_gait(hero,Vector2(1,0),0.0)
	var max_side_swing:=0.0
	var opposite_side:=false
	var max_fwd_swing:=0.0
	for i in range(90):
		g.walk(hero,1.0,1.0/60.0,false,0.06,Vector2(1,0))
		max_side_swing=maxf(max_side_swing,absf(hero.get_node("LegL").rotation.z))
		max_fwd_swing=maxf(max_fwd_swing,absf(hero.get_node("LegL").rotation.x))
		if hero.get_node("LegL").rotation.z*hero.get_node("LegR").rotation.z<-0.02:
			opposite_side=true
	checks["strafe_side"]=float(hero.get_meta("loco_side",0.0))>0.9
	checks["strafe_legs_sideways"]=max_side_swing>0.2 and opposite_side
	checks["strafe_no_forward_swing"]=max_fwd_swing<0.08
	checks["strafe_hips_open"]=hero.get_node("Body").rotation.y>0.03
	# Backpedal inverts the sagittal cycle vs forward at the same phase.
	reset_gait(hero,Vector2(0,-1),PI*0.5)
	g.walk(hero,1.0,1.0/60.0,false,0.001,Vector2(0,-1))
	var leg_forward:float=hero.get_node("LegL").rotation.x
	reset_gait(hero,Vector2(0,1),PI*0.5)
	g.walk(hero,1.0,1.0/60.0,false,0.001,Vector2(0,1))
	var leg_back:float=hero.get_node("LegL").rotation.x
	checks["backpedal_fwd"]=float(hero.get_meta("loco_fwd",0.0))<-0.9
	checks["backpedal_inverts_swing"]=leg_forward>0.3 and leg_back<-0.3
	checks["backpedal_leans_back"]=hero.get_node("Body").rotation.x<0.0
	# Knee bend half-cycle flips when backpedaling (phase 0).
	reset_gait(hero,Vector2(0,-1),0.0)
	g.walk(hero,1.0,1.0/60.0,false,0.001,Vector2(0,-1))
	var knee_forward:float=hero.get_node("LegL/ShinL").rotation.x
	reset_gait(hero,Vector2(0,1),0.0)
	g.walk(hero,1.0,1.0/60.0,false,0.001,Vector2(0,1))
	var knee_back:float=hero.get_node("LegL/ShinL").rotation.x
	checks["backpedal_knee_timing"]=knee_forward<0.05 and knee_back>0.3
	# Directional speed: forward full, strafe -8%, backpedal -22%.
	checks["speed_forward_full"]=is_equal_approx(g.movement_speed(),3.75) and is_equal_approx(g.movement_speed(Vector2(0,-1)),3.75)
	checks["speed_strafe"]=is_equal_approx(g.movement_speed(Vector2(1,0)),3.75*0.92)
	checks["speed_backpedal"]=is_equal_approx(g.movement_speed(Vector2(0,1)),3.75*0.78)
	var diag:float=g.movement_speed(Vector2(1,1))
	checks["speed_diag_between"]=diag<g.movement_speed(Vector2(1,0)) and diag>g.movement_speed(Vector2(0,1))*0.95
	# Zombie clock follows real stride: full, stopped, recoil-slowed, attack.
	g.spawn_wave_actor("walker",Vector3(0,0,15),0)
	await process_frame
	var walker:Node3D=g.wave_actors[g.wave_actors.size()-1]
	Motion.animate(walker,"walker",1.0,-1.0,0.0,0.1)
	var rate_full:=float(walker.get_meta("anim_clock_rate",0.0))
	var clip_full:=float(walker.get_meta("glb_anim_speed",0.0))
	Motion.animate(walker,"walker",0.0,-1.0,0.0,0.1)
	var rate_stopped:=float(walker.get_meta("anim_clock_rate",0.0))
	var clip_stopped:=float(walker.get_meta("glb_anim_speed",0.0))
	Motion.animate(walker,"walker",0.34,-1.0,0.47,0.1)
	var rate_recoil:=float(walker.get_meta("anim_clock_rate",0.0))
	Motion.animate(walker,"walker",0.0,0.1,0.0,0.1)
	var rate_attack:=float(walker.get_meta("anim_clock_rate",0.0))
	checks["clock_full_speed"]=is_equal_approx(rate_full,8.0)
	checks["clock_stopped_sway"]=rate_stopped<1.0 and rate_stopped>0.0
	checks["clock_recoil_slows"]=rate_recoil<rate_full*0.4 and rate_recoil>rate_stopped
	checks["clock_attack_plants"]=is_equal_approx(rate_attack,2.0)
	checks["clip_no_foot_slide"]=clip_full>1.0 and clip_stopped<0.2
	# Clock advance is proportional to rate, not wall time alone.
	walker.set_meta("anim_clock",0.0)
	Motion.animate(walker,"walker",1.0,-1.0,0.0,0.5)
	var advanced_full:=float(walker.get_meta("anim_clock"))
	walker.set_meta("anim_clock",0.0)
	Motion.animate(walker,"walker",0.0,-1.0,0.0,0.5)
	var advanced_stopped:=float(walker.get_meta("anim_clock"))
	checks["clock_advance_proportional"]=advanced_full>3.9 and advanced_stopped<0.6
	print("STRAFE_CLOCK ",checks," rates=",rate_full,"/",rate_stopped,"/",rate_recoil,"/",rate_attack)
	var ok:=not checks.values().has(false)
	print("STRAFE_CLOCK RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
