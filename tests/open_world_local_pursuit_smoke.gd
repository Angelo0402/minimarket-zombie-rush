extends SceneTree
## Staged player positions on the shipped map; director spawns the real actors.
## After spawning, only the native AI moves enemies. No collision overrides.
const Cover=preload("res://levels/enemy_cover_navigation.gd")
var g
var ok:=true
var cases:=0
func _initialize()->void:call_deferred("run")
func fresh()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing:break
		await process_frame
	ok=ok and not g.intro_playing and g.endless_open_world
	g.set_process(false)
func clear_actors()->void:
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.d1_boarded_entry.release_route()
	g.d1_boarded_entry.routed_wave=g.wave
func chase(kind:String,p:Vector3,travel:=Vector3.ZERO)->void:
	clear_actors()
	g.wave=3
	g.player.position=p
	g.yaw=0.
	g.move_camera(1.)
	g.health=100
	g.horde_spawned=0
	g.horde_seen_waits=0
	g.wave_queue.assign([kind])
	g.horde_delay=0.
	for i in 5:
		g.update_horde(.4)
		if not g.wave_actors.is_empty():break
	if g.wave_actors.size()!=1 or not g.wave_queue.is_empty():
		print("PURSUIT NO SPAWN ",kind," ",p)
		ok=false
		return
	var a:Node3D=g.wave_actors[0]
	var origin:=a.position
	var frames:=0
	g.horde_delay=1000.
	while frames<4200 and g.health==100:
		if frames<90 and travel!=Vector3.ZERO:
			g.player.position=g.constrain_move(g.player.position,g.player.position+travel)
		g.tick+=1./60.
		g.process_wave(1./60.)
		frames+=1
	var damage:int={"walker":12,"runner":8,"brute":23}[kind]
	var passed:bool=g.health==100-damage and g.wave==3 and g.wave_actors==[a] and a.position.distance_to(origin)>1.
	cases+=1
	ok=ok and passed
	print("PURSUIT ",kind," player=",p," site=",origin," end=",a.position," frames=",frames," hp=",g.health," pass=",passed)
func clear_round(p:Vector3)->void:
	clear_actors()
	g.player.position=p
	g.yaw=0.
	g.move_camera(1.)
	g.health=100
	g.wave=3
	g.start_wave()
	var total:int=g.wave_actors.size()+g.wave_queue.size()
	var peak:=0
	var kills:=0
	for f in 18000:
		g.tick+=1./60.
		g.process_wave(1./60.)
		peak=maxi(peak,g.wave_actors.size())
		if g.wave!=3 or g.health<=0:break
		for a in g.wave_actors.duplicate():
			if not a.has_meta("d1_ground_elapsed") and a.position.distance_to(p)<1.5 and Cover.sight_clear(g,p,a.position):
				g.hit_wave_enemy(a,a.position+Vector3.UP,1)
				if not g.wave_actors.has(a):kills+=1
	var passed:bool=g.wave==4 and total==8 and kills==total and peak<=5 and g.health>0 and not g.resetting_run
	ok=ok and passed
	print("PURSUIT ROUND ",p," wave=",g.wave," kills=",kills," total=",total," peak=",peak," hp=",g.health," pass=",passed)
func window_contact(interior:bool)->void:
	await fresh()
	var w:Node3D=g.d1_boarded_entry
	var a:Node3D=w.actor
	if not is_instance_valid(a):
		ok=false
		return
	g.wave_queue.clear()
	for other in g.wave_actors.duplicate():
		if other!=a:
			g.wave_actors.erase(other)
			other.queue_free()
	if interior:g.player.position=Vector3(0,0,4.)
	var n:=0
	while g.health==100 and n<2400:
		g.tick+=1./60.
		g.process_wave(1./60.)
		n+=1
	var passed:bool=g.health==88 and w.boards==0 and w.actor!=a and g.wave_actors==[a] and g.wave==1
	ok=ok and passed
	print("PURSUIT WINDOW interior=",interior," frames=",n," hp=",g.health," pass=",passed)
func run()->void:
	seed(948612)
	await fresh()
	for p in [Vector3(-23,0,29.5),Vector3(-20,0,13),Vector3(-19.5,0,22),Vector3(-10.45,0,35.45),Vector3(-10.1,0,47.4),Vector3(-2.8,0,58.4),Vector3(10.45,0,35.45),Vector3(10.2,0,47.4),Vector3(5.8,0,60)]:
		for kind in ["walker","runner","brute"]:chase(kind,p)
	for z:float in [14.7,28.2]:
		for kind in ["walker","runner","brute"]:chase(kind,Vector3(-19,0,z),Vector3(.08,0,0))
	for z:float in [64.49,64.5,68.]:
		for kind in ["walker","runner","brute"]:chase(kind,Vector3(0,0,z),Vector3(0,0,.05 if z<64.5 else -.05))
	for p in [Vector3(-19,0,22),Vector3(10.2,0,47.4)]:clear_round(p)
	await window_contact(true)
	await window_contact(false)
	print("LOCAL PURSUIT cases=",cases," PASS=",ok)
	quit(0 if ok else 1)
