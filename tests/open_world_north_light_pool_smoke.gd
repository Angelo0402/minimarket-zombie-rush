extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var pool = current_scene.get_node_or_null("OpenWorldNorth/StreetLightPool")
	if not pool:
		quit(1)
		return
	var ok: bool = pool.get_child_count()==4
	for z in [50,70,76,106,112,118,154,170]:
		pool.update_at(Vector3(0,0,z))
		var active := 0
		for lamp: OmniLight3D in pool.get_children():
			ok = ok and not lamp.shadow_enabled and lamp.light_energy >= 0.0 and lamp.light_energy <= 1.100001
			if not lamp.visible: continue
			active+=1
			var at := lamp.position
			var x := 4.78 if at.z<118. else 4.35
			var y := 3.33 if at.z<118. else 3.22
			var color := Color("#72cad1") if at.x<0. else Color("#efa35d")
			ok = ok and absf(at.z-z)<12. and at.z in pool.ROWS and is_equal_approx(absf(at.x),x) and is_equal_approx(at.y,y) and lamp.light_color.is_equal_approx(color)
		var expected := 0 if z in [50,170] else (4 if z in [76,112] else 2)
		ok = ok and active==expected
	pool.update_at(Vector3(0,40,106))
	for lamp: OmniLight3D in pool.get_children(): ok = ok and not lamp.visible
	print("NORTH_LIGHT_POOL: four slots, correct warm/cyan heads, bounded fade, no shadows: ",ok)
	quit(0 if ok else 1)
