extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	var expand = g.get_node_or_null("OpenWorldExpand")
	var Expand := load("res://levels/open_world_expand.gd")
	var ok: bool = expand != null
	var old_area: float = Expand.OLD_AREA_M2
	var new_area: float = old_area + Expand.new_area_m2()
	ok = ok and new_area >= old_area * 1.8
	var stepped: Vector3 = Vector3(-20.0, 0, 24.0)
	for i in range(24):
		stepped = g.constrain_move(stepped, stepped + Vector3(-1.0, 0, 0))
	ok = ok and stepped.x < -32.0
	var north := stepped
	for i in range(28):
		north = g.constrain_move(north, north + Vector3(0, 0, 1.0))
	ok = ok and north.z > 46.0
	var east: Vector3 = Vector3(12.0, 0, 49.2)
	for i in range(22):
		east = g.constrain_move(east, east + Vector3(1.0, 0, 0))
	ok = ok and east.x > 26.0
	var site: Vector3 = expand.spawn_site(Vector3(-40.5, 0, 30.0), 0)
	ok = ok and site.is_finite()
	ok = ok and expand.get_node_or_null("ExpandCanalWater") != null
	ok = ok and expand.get_node_or_null("ExpandWetStreetWest") != null
	ok = ok and g.has_node("DistritoV3PRUEBA") and g.has_node("DotVisualPass")
	print("MAP_EXPAND old_m2=", old_area, " new_m2=", new_area, " step=", stepped, " north=", north, " east=", east, " spawn=", site)
	print("MAP_EXPAND_SMOKE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
