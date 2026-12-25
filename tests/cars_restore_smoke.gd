extends SceneTree
## Angelo: pon los carros que estaban antes. Pack3 (a5eeae5) must keep its
## painted textures; visual12 shader must not white them out, and expansion
## cars must use the same spawn_car path as the alarm cars.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in range(120):
		if not g.intro_playing:
			break
		await process_frame
	g.intro_playing = false
	# Let Visual12Runtime deferred apply run.
	for i in range(30):
		await process_frame
	var failures: Array[String] = []
	if g.cars.size() != 4:
		failures.append("alarm cars=%d" % g.cars.size())
	var expand = g.get_node_or_null("OpenWorldExpand")
	var expand_cars := 0
	if expand:
		for child in expand.get_children():
			if String(child.name).begins_with("ExpandCar"):
				expand_cars += 1
	if expand_cars < 8:
		failures.append("expand cars=%d" % expand_cars)
	var bodies := 0
	var textured := 0
	var shadered := 0
	var optics := 0
	for node in g.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.name.contains("_Body_"):
			bodies += 1
			var mat := mi.get_active_material(0)
			if mat is ShaderMaterial:
				shadered += 1
			elif mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
				textured += 1
		if mi.name.contains("_Optics_"):
			optics += 1
			if mi.get_active_material(0) is ShaderMaterial:
				shadered += 1
	if bodies < 12:
		failures.append("car bodies=%d" % bodies)
	if textured != bodies:
		failures.append("textured bodies %d/%d" % [textured, bodies])
	if shadered > 0:
		failures.append("shadered car meshes=%d" % shadered)
	if optics < 12:
		failures.append("car optics=%d" % optics)
	print("CARS_RESTORE ", "PASS" if failures.is_empty() else "FAIL", " ", failures,
		" alarm=", g.cars.size(), " expand=", expand_cars,
		" bodies=", bodies, " textured=", textured, " optics=", optics)
	quit(0 if failures.is_empty() else 1)
