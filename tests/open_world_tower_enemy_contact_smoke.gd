extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	seed(499)
	change_scene_to_file("res://menu/title.tscn");await scene_changed
	current_scene.play.pressed.emit();await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing and not g.wave_actors.is_empty():break
		await process_frame
	g.player.position=Vector3(14.5,0,84)
	var l=g.tower_lift
	if not l.request():print("FAIL lift");quit(1);return
	for i in 120:
		await process_frame
		if not l.riding:break
	var hp:int=g.health
	for i in 2100:
		await process_frame
		if g.health<hp:
			var local:int=0
			for a in g.wave_actors:
				if a.get_meta(&"tower_arcade_actor",false):local+=1
			print("PASS local enemy contact hp ",hp," -> ",g.health," local=",local)
			quit(0 if local>0 and g.health>0 else 1)
			return
	print("FAIL no local attack"," actors=",g.wave_actors.size()," hp=",g.health)
	quit(1)
