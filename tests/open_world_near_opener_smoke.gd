extends SceneTree
const V=preload("res://levels/d1_spawn_visibility.gd")
var g
var ok:=true
var probes:=0
func _initialize()->void:call_deferred("run")
func check(a:Node3D)->void:
	var cam:Camera3D=g.camera
	var scale_factor:=1.54 if a.get_meta("kind")=="brute" else 1.
	var hidden:=V.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.,a.position,g.d1_opaque_spawn_cover,V.HALF_WIDTH*scale_factor,V.HEIGHT*scale_factor)
	var d:float=a.position.distance_to(g.player.position)
	var good:bool=(hidden or a.has_meta("d1_ground_elapsed")) and d>=4 and d<=24
	if a.has_meta("d1_ground_elapsed"):
		var mount:Node3D=a.get_meta("walker_visual")
		good=good and mount.has_meta("ground_base") and mount.position.y < float(mount.get_meta("ground_base").y)-1.8
	probes+=1
	print("OPENER ",a.get_meta("kind")," d=",d," hidden=",hidden," ground=",a.has_meta("d1_ground_elapsed")," ok=",good)
	ok=ok and good
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	ok=ok and g.wave_actors.size()==2 and is_instance_valid(g.d1_boarded_entry.actor)
	for a in g.wave_actors:check(a)
	for i in 1000:
		if not g.intro_playing:break
		await process_frame
	g.set_process(false)
	for rn in [1,3]:
		for yaw in [0.,PI]:
			for pos in [Vector3(0,0,20),Vector3(-23,0,29.5),Vector3(9.15,0,24.15),Vector3(0,0,-5.)]:
				for a in g.wave_actors:a.queue_free()
				g.wave_actors.clear()
				g.d1_boarded_entry.release_route()
				g.d1_boarded_entry.routed_wave=-1
				g.player.position=pos
				g.yaw=yaw
				g.move_camera(1.)
				g.wave=rn
				g.start_wave()
				var expected:Array=g.CAMPAIGN_OPENERS.get(1,g.WAVES)[rn-1].duplicate()
				expected.append_array(g.REINFORCEMENTS[0][rn-1])
				# No vacuous pass with a permanently queued opener.
				ok=ok and g.wave_actors.size()==g.CAMPAIGN_OPENERS.get(1,g.WAVES)[rn-1].size()
				var actual:Array=[]
				for a in g.wave_actors:
					actual.append(a.get_meta("kind"))
					check(a)
				actual.append_array(g.wave_queue)
				ok=ok and actual==expected
				var w=g.d1_boarded_entry
				var a:Node3D=w.actor
				if pos.x<-15.1:ok=ok and not is_instance_valid(a)
				if pos==Vector3(0,0,20) and yaw==0.:
					ok=ok and is_instance_valid(a)
					if not is_instance_valid(a):continue
					var start:=a.position
					var boards:int=w.boards
					var n:=0
					g.horde_delay=1000.
					while a.has_meta("d1_ground_elapsed") and n<80:
						g.hit_wave_enemy(a,a.position,999)
						g.process_wave(1./60.)
						ok=ok and a.position==start and w.actor==a and w.boards==boards and g.wave_actors.has(a)
						n+=1
					print("WINDOW protected ticks=",n)
					ok=ok and n==68 and w.age==0. and w.actor==a and not a.has_meta("d1_ground_elapsed") and a.has_meta("walker_window_presenting")
					var mount:Node3D=a.get_meta("walker_visual")
					ok=ok and mount.position.distance_to(mount.get_meta("ground_base"))<.001
	# All locations blocked: preserve the full opener suffix, then consume once
	# after the temporary test-only obstruction is removed.
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.d1_boarded_entry.release_route()
	g.d1_boarded_entry.routed_wave=-1
	g.player.position=Vector3(-23,0,29.5)
	g.yaw=0.
	g.move_camera(1.)
	g.wave=3
	g.map_boxes.append(AABB(Vector3(-40,-1,0),Vector3(80,8,40)))
	g.start_wave()
	var queue:Array=g.wave_queue.duplicate()
	for i in 5:g.update_horde(.4)
	var blocked:bool=g.wave_actors.is_empty() and queue.slice(0,3)==["walker","runner","brute"] and g.wave_queue==queue
	g.map_boxes.pop_back()
	g.update_horde(.4)
	var resumed:bool=g.wave_actors.size()==1 and g.wave_queue==queue.slice(1)
	if resumed:check(g.wave_actors[0])
	ok=ok and blocked and resumed
	print("NEAR blocked=",blocked," resumed=",resumed," probes=",probes," PASS=",ok)
	print("NEAR OPENERS PASS=",ok)
	quit(0 if ok else 1)
