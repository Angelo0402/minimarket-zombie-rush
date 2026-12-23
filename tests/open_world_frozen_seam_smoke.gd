extends SceneTree
## Isolate pursuit by staging only the starting positions and holding the boss cast.
## Real Title -> Play, real director actors, production movement every tick.
const Boss=preload("res://levels/open_world_boss_spawn.gd")
const Dog=preload("res://levels/open_world_firehound_spawn.gd")
func _initialize():run.call_deferred()
func run():
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var old=Vector3(0,0,160)
	var dest=g.constrain_move(old,Vector3(0,0,198))
	g.player.position=Vector3(0,0,194)
	var cam:Camera3D=g.camera
	cam.look_at_from_position(Vector3(0,2.5,191),Vector3(0,1,196),Vector3.UP)
	var boss:Vector3=Boss.select(g)
	var dog:Vector3=Dog.select(g)
	print("DEPOT SEAM: reachable=",dest," boss=",boss," dog=",dog," sector=",g.tower_floor_id())
	for a in g.wave_actors.duplicate():
		g.wave_actors.erase(a)
		a.queue_free()
	g.wave_queue.clear()
	var both=dest.z>=197.9 and boss.is_finite() and dog.is_finite() and g.tower_floor_id()==1
	for kind:String in ["firehound","street_boss"]:
		var x:float=-7. if kind=="firehound" else 7.
		var start=Vector3(x,0,159.)
		g.wave=5 if kind=="firehound" else 11
		g.wave_queue.clear()
		g.wave_queue.append(kind)
		g.horde_delay=0
		g.player.position=Vector3(0,0,194)
		g.update_horde(.1)
		if g.wave_actors.is_empty():print("no spawn ",kind);quit(1);return
		var a=g.wave_actors.back()
		a.position=start
		if kind=="street_boss":
			g.BossFire.clear(a)
			a.set_meta(&"boss_fire_cooldown",9999.)
		for target:Vector3 in [Vector3(0,0,180),start]:
			g.player.position=target
			g.health=100
			g.horde_delay=999.
			var crossed=false
			for step in 4800:
				var before:Vector3=a.position
				g.tick+=1./60.
				g.process_wave(1./60.)
				if (before.z<164.3)!=(a.position.z<164.3):
					crossed=true
					both=both and absf(a.position.x)<3.
				both=both and before.distance_to(a.position)<.15
				if a.position.distance_to(target)<1.6:break
			print("CHASE ",kind," ",start," -> ",target," actual ",a.position)
			both=both and crossed and a.position.distance_to(target)<1.6
		g.wave_actors.erase(a)
		a.queue_free()
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	quit(0 if both else 1)
