extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node3D=load("res://levels/night_district.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	await process_frame
	var active_peak:=0
	for i in range(11000):
		g._process(1.0/60.0)
		if g.resetting_run or g.wave_cleared:
			break
		active_peak=maxi(active_peak,g.wave_actors.size())
		if i%19==18:
			for actor:Node3D in g.wave_actors.duplicate():
				g.hit_wave_enemy(actor,actor.position+Vector3.UP*0.9,20)
		if i%60==0:
			await process_frame
	var ok:bool=g.wave_cleared and g.wave==3 and g.enemies_downed==72 and g.wave_actors.is_empty() and g.wave_queue.is_empty() and not g.has_next_district()
	print("NIGHT RUN CLEAR ",ok," waves=",g.wave," kills=",g.enemies_downed," cap=",active_peak," remaining=",g.wave_actors.size()+g.wave_queue.size()," not_campaign=",not g.has_next_district())
	quit(0 if ok else 1)
