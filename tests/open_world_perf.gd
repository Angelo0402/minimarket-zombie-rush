extends SceneTree

func _initialize()->void:
	call_deferred("run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func run()->void:
	change_scene_to_file("res://levels/open_world.tscn")
	await frames(8)
	var g:Node=current_scene
	if not is_instance_valid(g) or not is_instance_valid(g.swarm):
		print("OPEN WORLD PERF FAIL load")
		quit(1)
		return
	for i in range(30):
		g._process(1.0/60.0)
		g.swarm._process(1.0/60.0)
	var samples:Array[float]=[]
	for i in range(90):
		var t0:=Time.get_ticks_usec()
		g._process(1.0/60.0)
		g.swarm._process(1.0/60.0)
		samples.append(float(Time.get_ticks_usec()-t0)/1000.0)
	samples.sort()
	var avg:=0.0
	for s in samples:
		avg+=s
	avg/=float(samples.size())
	var p95:float=samples[int(samples.size()*0.95)]
	var counts:Dictionary=g.swarm.counts()
	print("OPEN WORLD PERF rigs=",counts.rigs," close=",counts.close," mid=",counts.mid," far=",counts.far," impostors=",counts.impostors," wave=",g.wave_actors.size()," avg_ms=",snappedf(avg,0.01)," p95_ms=",snappedf(p95,0.01)," headless_sim_only=true")
	quit(0)
