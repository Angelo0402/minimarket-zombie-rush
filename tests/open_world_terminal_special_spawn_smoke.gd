extends SceneTree
const Vis:=preload("res://levels/d1_spawn_visibility.gd")
func _initialize()->void: call_deferred("run")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	var rounds:Array=[5,10,15]
	if "--all-specials" in OS.get_cmdline_user_args(): rounds.append(11)
	if "--boss-only" in OS.get_cmdline_user_args(): rounds=[11]
	var fails:=0
	var drains:=0
	for n in rounds:
		for x in [-4.,0.,4.]:
			for z in [160.,162.]:
				for yaw in [-22.5,0.,22.5]:
					var why:=probe(g,n,Vector3(x,0,z),deg_to_rad(yaw))
					if why!="":
						fails+=1
						print("FAIL R",n," x=",x," z=",z," yaw=",yaw," ",why)
					await process_frame
		if n!=11:
			var drained:=clear_staged_round(g,n)
			print("TERMINAL full R",n," distinct dogs=",drained," expected=",g.DOG_COUNTS[n])
			drains+=1
			if drained!=int(g.DOG_COUNTS[n]):fails+=1
	print("TERMINAL cases=",18*rounds.size()," full_drains=",drains," failures=",fails)
	quit(1 if fails else 0)
func probe(g,n:int,p:Vector3,y:float)->String:
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.street_boss_scheduled_round=-1
	g.player.position=p
	g.yaw=y
	g.move_camera()
	g.wave=n
	g.start_wave()
	var original:Array=g.wave_queue.duplicate()
	var boss:=n==11
	var expected:Array=["street_boss","street_custodian"] if boss else ["firehound"]
	if original.slice(0,expected.size())!=expected:return "bad director reservation"
	if not boss and original.count("firehound")!=int(g.DOG_COUNTS[n]):return "wrong dog count"
	var cam:Camera3D=g.camera
	for idx in expected.size():
		var found:=false
		for f in 190:
			g.update_horde(1./60.)
			if g.wave_actors.size()==idx:
				if g.wave_queue!=original.slice(idx):return "changed queue during retry"
				continue
			if g.wave_actors.size()!=idx+1 or g.wave_queue!=original.slice(idx+1):return "wrong queue suffix"
			var a:Node3D=g.wave_actors[idx]
			var kind:="street_custodian" if a.get_meta("custodian_boss",false) else ("street_boss" if a.get_meta("street_boss",false) else ("firehound" if a.get_meta("firehound",false) else "other"))
			if kind!=expected[idx]:return "wrong actor "+kind
			var pos:=a.global_position
			var d:=pos.distance_to(p)
			if d<(10. if boss else 7.) or d>24.01:return "out of radius "+str(d)
			if not Vis.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.,pos,g.d1_opaque_spawn_cover,1.55 if boss else 1.1,3.9 if boss else 1.35):return "visible "+kind
			found=true
			break
		if not found:return "stalled "+str(expected[idx])
	return ""


# The player is staged once; actors are not teleported, and deaths go through
# the real damage/reward path. The camera stays at its native shoulder pose.
func clear_staged_round(g,n:int)->int:
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.player.position=Vector3(0,0,162)
	g.yaw=0
	g.move_camera()
	g.wave=n
	g.start_wave()
	var ids:Dictionary={}
	var cam:Camera3D=g.camera
	for f in 12000:
		g.process_wave(1./60.)
		for a in g.wave_actors.duplicate():
			if not a.get_meta("firehound",false) or ids.has(a.get_instance_id()):return -1
			var pos:Vector3=a.global_position
			if not Vis.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.,pos,g.d1_opaque_spawn_cover,1.1,1.35):return -2
			ids[a.get_instance_id()]=true
			g.hit_wave_enemy(a,pos,999)
		if g.wave_queue.is_empty() and g.wave_actors.is_empty() and g.wave_delay>0:return ids.size()
	return -3
