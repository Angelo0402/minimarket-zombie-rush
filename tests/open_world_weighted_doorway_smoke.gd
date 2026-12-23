extends SceneTree
## Actual title-to-play weighted enemies, both models, either side of front door.
var g:Node3D
func _initialize()->void:call_deferred("run")
func fresh()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.wave=3
	g.horde_delay=1000
	g.d1_boarded_entry.release_route()
	g.d1_boarded_entry.routed_wave=g.wave
func test(kind:String,outer:bool,slot:int)->Dictionary:
	g.player.position=Vector3(0,0,6.4 if outer else 12.1)
	g.health=100
	var start:=Vector3(-2.22,0,10.4 if outer else 7.8)
	g.spawn_wave_actor(kind,start,slot)
	var a:Node3D=g.wave_actors.back()
	a.set_meta("swing",0.1)
	var path:bool=g.endless_open_world and not g.intro_playing and a.get_meta("muse_zombie",false)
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
	for slot in [0,1]:
		for outer in [true,false]:
			for kind:String in ["walker","runner","brute"]:
				var sample:=test(kind,outer,slot)
				traces["%s,%s,%s"%[slot,kind,outer]]=sample
				ok=ok and sample.allowed
	print("MARKET_DOOR_ROUTE ",JSON.stringify(traces))
	quit(0 if ok else 1)
