extends SceneTree
var g:Node3D
func _initialize()->void:call_deferred("run")
func fresh()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	for a:Node3D in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.horde_delay=1000
	g.wave=3
func test(kind:String,outer:bool)->Dictionary:
	g.player.position=Vector3(0,0,6.4 if outer else 12.1)
	g.health=100
	var start:=Vector3(-2.22,0,10.4 if outer else 7.8)
	g.spawn_wave_actor(kind,start,0)
	var a:Node3D=g.wave_actors.back()
	a.set_meta("swing",0.1)
	var path:=true
	var crossed_at:=0.
	var cross_x:=99.
	var ingate:=false
	for i in range(780):
		var prev:=a.position
		g.tick+=1./60.
		g.process_wave(1./60.)
		var p:=a.position
		if p.z>8.91 and p.z<9.16:
			ingate=true
			path=path and absf(p.x)<1.17
		if (outer and p.z<8.7) or (not outer and p.z>9.36):
			crossed_at=float(i)/60.
			cross_x=p.x
			break
		if prev.distance_to(p)>.25:path=false
	a.queue_free()
	g.wave_actors.erase(a)
	return {"allowed":path and ingate and crossed_at>0.0,"cross_t":crossed_at,"x":cross_x}
func run()->void:
	await fresh()
	var traces:Dictionary={}
	var ok:=true
	for outer in [true,false]:
		for kind:String in ["walker","runner","brute"]:
			var sample:=test(kind,outer)
			traces["%s,%s"%[kind,outer]]=sample
			ok=ok and sample.allowed
	print("MARKET_DOOR_ROUTE ",JSON.stringify(traces))
	quit(0 if ok else 1)
