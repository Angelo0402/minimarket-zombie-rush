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
	var failures: Array[String] = []
	var env: Environment = g.get_world_3d().environment
	if env == null or env.tonemap_mode != Environment.TONE_MAPPER_ACES:
		failures.append("12 ACES missing")
	if env == null or not env.glow_enabled:
		failures.append("11 bloom missing")
	if g.get_node_or_null("DotSoftMoonShadows") == null:
		failures.append("05 shadows missing")
	var distrito = g.get_node_or_null("DistritoV3PRUEBA")
	var shaded := 0
	if distrito:
		for child in distrito.find_children("*", "MeshInstance3D", true, false):
			if child.get_surface_override_material(0) is ShaderMaterial:
				shaded += 1
	if shaded < 20:
		failures.append("01-04 distrito materials missing")
	var expand = g.get_node_or_null("OpenWorldExpand")
	var expand_shaded := 0
	if expand:
		for child in expand.get_children():
			if child is MeshInstance3D and (child as MeshInstance3D).material_override is ShaderMaterial:
				expand_shaded += 1
			elif child is MultiMeshInstance3D:
				var mm := child as MultiMeshInstance3D
				if mm.multimesh and mm.multimesh.mesh and mm.multimesh.mesh.material is ShaderMaterial:
					expand_shaded += 1
	if expand_shaded < 3:
		failures.append("01-04 expansion materials missing")
	var fx = root.get_node_or_null("AtmosphereFx")
	if fx == null:
		failures.append("atmosphere missing")
	else:
		fx.set_effect("sss", true)
		fx.set_effect("reflect", true)
		fx.set_effect("caustics", true)
		fx.set_effect("fog", true)
		await process_frame
		await process_frame
		var status: Dictionary = fx.status()
		if int(status.skinned) <= 0:
			failures.append("06 SSS missing")
		if not bool(status.wet_sheet):
			failures.append("07 reflection missing")
		if int(status.caustic_meshes) <= 0:
			failures.append("08 caustics missing")
		if int(status.shafts) <= 0:
			failures.append("10 fog shafts missing")
	var rim := false
	for actor in g.wave_actors:
		if actor.has_meta(&"walker_mesh"):
			var mesh := actor.get_meta(&"walker_mesh") as MeshInstance3D
			if mesh and mesh.mesh:
				for s in mesh.mesh.get_surface_count():
					var mat := mesh.get_active_material(s)
					if mat is StandardMaterial3D and (mat as StandardMaterial3D).rim_enabled:
						rim = true
	if not rim:
		# Balanced/quality should rim walkers; performance may disable it.
		var profile := "balanced"
		var pass_node = g.get_node_or_null("DotVisualPass")
		if pass_node:
			profile = str(pass_node.profile)
		if profile != "performance":
			failures.append("09 fresnel rim missing")
	print("VISUAL12_COMPLETE ", "PASS" if failures.is_empty() else "FAIL", " ", failures, " distrito=", shaded, " expand=", expand_shaded)
	quit(0 if failures.is_empty() else 1)
