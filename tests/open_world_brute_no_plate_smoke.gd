extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var ok:=true
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave=3
	for slot in [0,1]:
		g.horde_spawned=slot
		g.spawn_wave_actor("brute",Vector3(0,0,20.+slot*3.),slot)
		var a:Node3D=g.wave_actors.back()
		var rig:Skeleton3D=a.get_meta("walker_rig",null)
		var pass_case:bool=is_instance_valid(rig) and rig.get_bone_count()==23 and a.scale.is_equal_approx(Vector3.ONE*1.54) and int(a.get_meta("hp"))==8 and a.find_child("HeavyChestHarness",true,false)==null and a.find_child("SalvagedPlateYoke",true,false)==null
		g.hit_wave_enemy(a,a.position+Vector3.UP,1)
		pass_case=pass_case and int(a.get_meta("hp"))==7
		print("BRUTE plate removed slot=",slot," pass=",pass_case)
		ok=ok and pass_case
	quit(0 if ok else 1)
