extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func isolate(g: Node3D, kind: String, n: int) -> Node3D:
	for z in g.wave_actors:
		z.free()
	g.wave_actors.clear()
	g.wave=n
	g.start_wave()
	var actor:Node3D=null
	for z in g.wave_actors.duplicate():
		if actor==null and z.get_meta("kind")==kind:
			actor=z
		else:
			g.wave_actors.erase(z)
			z.free()
	return actor

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	g.player.position=Vector3(0,0,17.3)
	var runner:=isolate(g,"runner",2)
	runner.position=Vector3(0,0,13.0)
	var saw_motion:=false
	for i in range(18):
		g.process_wave(1.0/60.0)
		# GLB runner: shamble/reach clip driven by real stride.
		saw_motion=saw_motion or float(runner.get_meta("glb_anim_speed",0.0))>1.2
	var runner_stride:float=runner.position.z-13.0
	var walker:=isolate(g,"walker",1)
	walker.position=Vector3(0,0,13.0)
	for i in range(18):
		g.process_wave(1.0/60.0)
	var ok:bool=saw_motion and runner_stride>0.65 and walker.position.z-13.0<0.42
	walker.position=Vector3(0,0,16.55)
	walker.set_meta("swing",0.0)
	g.process_wave(1.0/60.0)
	g.hit_wave_enemy(walker,walker.position+Vector3.UP,1)
	ok=ok and float(walker.get_meta("attack"))<0 and float(walker.get_meta("recoil"))>0
	var brute:=isolate(g,"brute",3)
	brute.position=Vector3(0,0,16.1)
	brute.set_meta("swing",0.0)
	var health_before:int=g.health
	for i in range(35):
		g.process_wave(1.0/60.0)
	ok=ok and g.health==health_before and absf(float(brute.get_meta("glb_lean",0.0)))>0.05
	for i in range(16):
		g.process_wave(1.0/60.0)
	ok=ok and g.health==health_before-23
	for i in range(12):
		g.process_wave(1.0/60.0)
	ok=ok and g.health==health_before-23
	brute.set_meta("attack",-1.0)
	brute.set_meta("swing",0.0)
	g.process_wave(1.0/60.0)
	g.player.position.z+=2.6
	for i in range(61):
		g.process_wave(1.0/60.0)
	ok=ok and g.health==health_before-23
	print("MOTION saw=",saw_motion," runner_stride=",runner_stride," brute_lean=",brute.get_meta("glb_lean",0.0)," health=",g.health,"/",health_before)
	print("PASS: runner gait, articulated poses, interruptible walker, heavy wind-up and timed single-hit or dodge" if ok else "FAIL: animation or attack timing")
	quit(0 if ok else 1)
