extends SceneTree
const Visibility=preload("res://levels/d1_spawn_visibility.gd")
var g
var ok:=true
func _initialize()->void:call_deferred("run")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing:break
		await process_frame
	g.set_process(false)
	root.size=Vector2i(1560,720)
	ok=g.endless_open_world and not g.intro_playing
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	for slot in [0,1]:
		for kind in ["runner","brute"]:
			for exposed in [true,false]:
				probe(kind,exposed,slot,1)
				probe(kind,exposed,slot,3)
	for kind in ["runner","brute"]:blocked_probe(kind)
	quit(0 if ok else 1)
func blocked_probe(kind:String)->void:
	g.wave=3
	g.player.position=Vector3(0,0,20)
	g.yaw=0.
	g.move_camera(1.)
	g.wave_queue.assign([kind,"walker"])
	g.horde_delay=0.
	g.horde_seen_waits=0
	# Test-only blocker: occupy every south candidate including directed sites.
	g.map_boxes.append(AABB(Vector3(-40,-1,0),Vector3(80,8,40)))
	for i in 5:g.update_horde(.4)
	var held:bool=g.wave_actors.is_empty() and g.wave_queue==[kind,"walker"]
	g.map_boxes.pop_back()
	g.update_horde(.4)
	var resumed:bool=g.wave_actors.size()==1 and g.wave_queue==["walker"]
	print("SOUTH blocked ",kind," held=",held," resumed=",resumed)
	ok=ok and held and resumed
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
func probe(kind:String,exposed:bool,slot:int,wave:int)->void:
	g.wave=wave
	g.horde_spawned=slot
	g.player.position=Vector3(0,0,20 if wave==1 else 26)
	g.yaw=0. if exposed else PI
	g.move_camera(1.)
	g.wave_queue.assign([kind,"walker"])
	g.horde_delay=0.
	g.horde_seen_waits=0
	var cash:int=g.money
	var hp:int=g.health
	var retries:=0
	for i in 3:
		g.update_horde(.4)
		if not g.wave_actors.is_empty():break
		retries+=1
		ok=ok and g.wave_queue==[kind,"walker"]
	if g.wave_actors.size()!=1:
		ok=false
		print("No actor ",kind," retries=",retries)
		return
	var a:Node3D=g.wave_actors[0]
	var c:Camera3D=g.camera
	var scale_factor:=1.54 if kind=="brute" else 1.0
	var hidden:=Visibility.hidden(c,c.get_frustum(),c.global_position-c.global_basis.z*3.,a.position,g.d1_opaque_spawn_cover,Visibility.HALF_WIDTH*scale_factor,Visibility.HEIGHT*scale_factor)
	var expected_model:String=["repartidora_freezer.glb","cajero_nocturno.glb"][slot]
	var started:=a.has_meta("d1_ground_elapsed")
	var model:String=a.get_meta("walker_model_path","")
	var mount:Node3D=a.get_meta("walker_visual")
	var y_start:=mount.position.y
	var actor_hp:int=a.get_meta("hp")
	var frames:=0
	g.horde_delay=1000.
	while a.has_meta("d1_ground_elapsed") and frames<80:
		g.hit_wave_enemy(a,a.position+Vector3.UP,999)
		g.process_wave(1./60.)
		frames+=1
	var pass_case:bool=(not hidden and started and retries==2 and frames==68 and mount.position.y-y_start>1.7) if exposed else (hidden and not started and retries==0 and frames==0)
	if wave==3 and hidden:pass_case=not started and retries==0 and frames==0
	pass_case=pass_case and g.wave_actors==[a] and a.get_meta("walker_model_path")==model and model.ends_with(expected_model) and a.get_meta("walker_visual")==mount and a.get_meta("hp")==actor_hp and g.money==cash and g.health==hp and g.wave_queue==["walker"]
	print("SOUTH ",kind," slot=",slot," wave=",wave," site=",a.position," exposed=",exposed," hidden=",hidden," retries=",retries," protected_frames=",frames," rise=",mount.position.y-y_start," pass=",pass_case)
	ok=ok and pass_case
	g.wave_actors.clear()
	a.queue_free()
