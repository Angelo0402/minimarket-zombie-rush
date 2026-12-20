extends SceneTree
## GLB zombies: flinch lean, clip speed from real stride, collapse guard,
## and locomotion phase from real moved distance (blocked = legs stop).
const Motion=preload("res://zombie_motion.gd")

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.spawn_wave_actor("walker",Vector3(0,0,15),0)
	g.spawn_wave_actor("runner",Vector3(2,0,15),1)
	await process_frame
	await process_frame
	var walker:Node3D=g.wave_actors[g.wave_actors.size()-2]
	var runner:Node3D=g.wave_actors[g.wave_actors.size()-1]
	var checks:={}
	checks["glb_models"]=bool(walker.get_meta("is_glb",false)) and bool(runner.get_meta("is_glb",false))
	# Clip speed follows stride: full stride fast, stopped slow, hit slower.
	Motion.animate(walker,"walker",1.0,-1.0,0.0,0.1)
	var speed_fast:=float(walker.get_meta("glb_anim_speed",0.0))
	Motion.animate(walker,"walker",0.0,-1.0,0.0,0.1)
	var speed_stopped:=float(walker.get_meta("glb_anim_speed",0.0))
	checks["speed_from_stride"]=speed_fast>1.0 and speed_stopped<speed_fast*0.5
	# Real hit path: non-lethal damage leans the GLB root and slows the clip.
	g.hit_wave_enemy(walker,walker.position+Vector3(0,1.2,0),1,Vector3(0,0,1))
	checks["flinch_lean"]=walker.get_node("Body").rotation.length()>0.08
	checks["flinch_slows_clip"]=float(walker.get_meta("glb_anim_speed",9.0))<speed_stopped
	checks["flinch_survives"]=g.wave_actors.has(walker) and int(walker.get_meta("hp"))==2
	# Lethal hit: collapse guard freezes the clip, crumples, never crashes.
	g.hit_wave_enemy(runner,runner.position+Vector3(0,1.2,0),99,Vector3(0,0,1))
	var ap:=runner.get_node("Body").find_child("AnimationPlayer",true,false) as AnimationPlayer
	checks["collapse_guard"]=bool(runner.get_meta("collapsed",false)) and not g.wave_actors.has(runner)
	checks["collapse_freezes_clip"]=ap!=null and ap.speed_scale==0.0 and not ap.is_playing()
	# Animate after death must not revive lean/speed.
	Motion.animate(runner,"runner",1.0,-1.0,0.5,0.1)
	checks["dead_stays_dead"]=float(runner.get_meta("glb_anim_speed",9.0))==0.0
	await create_timer(0.65).timeout
	checks["collapse_falls"]=runner.rotation.x<-1.2
	# Locomotion phase from real distance: 0.62 m = quarter cycle (PI/2).
	var hero:Node3D=g.player
	hero.set_meta("loco_phase",0.0)
	hero.set_meta("loco_blend",1.0)
	g.walk(hero,1.0,1.0/60.0,false,0.62)
	checks["phase_real_delta"]=absf(float(hero.get_meta("loco_phase"))-PI*0.5)<0.01
	var phase_before:=float(hero.get_meta("loco_phase"))
	for i in range(30):
		g.walk(hero,1.0,1.0/60.0,false,0.0)
	checks["phase_blocked_stops"]=absf(float(hero.get_meta("loco_phase"))-phase_before)<0.001 and float(hero.get_meta("loco_blend"))<0.05
	print("GLB MOTION ",checks)
	var ok:=not checks.values().has(false)
	print("GLB MOTION RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _initialize()->void:
	call_deferred("run")
