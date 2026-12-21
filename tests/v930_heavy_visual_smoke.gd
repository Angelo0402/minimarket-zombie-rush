extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for frame in 1000:
		if not g.intro_playing:
			break
		await process_frame
	if g.district != 1 or g.intro_playing or not g.wave_mode:
		print("Heavy smoke failed to enter live D1")
		quit(1)
		return
	var where := Vector3(0,0,13.5)
	g.spawn_wave_actor("brute",where,0)
	var heavy:Node3D = g.wave_actors.back()
	var vest := heavy.find_child("BruteVest",true,false) as MeshInstance3D
	var art_ok:bool = vest != null and vest.mesh != null and vest.mesh.get_surface_count()==1 and heavy.get_meta(&"d1_heavy_vest",false)
	var size_ok:bool = heavy.scale.is_equal_approx(Vector3.ONE*1.54) and heavy.get_node("CharacterSkeleton").scale==Vector3.ONE
	var stats_ok:bool = heavy.get_meta("hp")==8 and is_equal_approx(heavy.get_meta("speed"),0.87)
	var contact:Dictionary = g.nearest_contact(where+Vector3(0,1,-1.1),where+Vector3(0,1,0.1))
	if contact.get("actor")==heavy:
		g.hit_wave_enemy(heavy,contact.point,1,Vector3.BACK)
	var hit_ok:bool = heavy.get_meta("hp")==7
	var scoped:=true
	for sample in [["walker",false],["runner",false],["brute",true]]:
		g.spawn_wave_actor(sample[0],where+Vector3(3,0,1),1,sample[1])
		var actor:Node3D=g.wave_actors.back()
		scoped=scoped and not actor.has_meta(&"d1_heavy_vest") and actor.find_child("BruteVest",true,false)==null
	print("D1 title→play deliberate production spawns: heavy art=",art_ok," root/rig scale=",size_ok," base stats=",stats_ok," hit registered=",hit_ok," walker/runner/boss untouched=",scoped)
	quit(0 if art_ok and size_ok and stats_ok and hit_ok and scoped else 1)
