extends SceneTree
## Bloque7 unificada5 smoke: night audio wired to special rounds +
## decimated CC0 props load under budget (opt bloque6).
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("B7 ", n, "=", c)
	if not c:
		fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var na: Node = g.night_audio
	check("night_audio_node", is_instance_valid(na))
	check("night_audio_streams", na.ambient.stream != null and na.dog.stream != null and na.boss.stream != null)
	check("night_audio_ambient_gate", na.ambient.playing == (g.night_district or (g.district == 1 and g.wave_mode))) # bloque8 completo
	var info: Dictionary = g.start_special_round(5)
	check("dogs5_alarm_audio", info.phase == "dogs" and na.dog_count == 1 and na.dog.playing)
	na._last_event_msec = -10000 # rounds are minutes apart in real play
	var binfo: Dictionary = g.start_special_round(11)
	check("boss11_sting_audio", binfo.phase == "boss" and na.boss_count == 1 and na.boss.playing)
	# Decimated props: total tris of the 7 models stays under opt budget.
	var names := ["cardboard_box_01", "plastic_crate_01", "metal_trash_can", "korean_fire_extinguisher_01", "wooden_crate_01", "trashbag", "Barrel_01"]
	var total := 0
	var loaded := 0
	for n in names:
		var ps = load("res://assets/props/" + n + "/" + n + ".gltf")
		if ps == null:
			continue
		loaded += 1
		var stack: Array = [ps.instantiate()]
		while stack.size() > 0:
			var node = stack.pop_back()
			for c in node.get_children():
				stack.append(c)
			if node is MeshInstance3D:
				for s in node.mesh.get_surface_count():
					total += node.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	print("B7 props_loaded=", loaded, " props_tris=", total)
	check("props_decimated", loaded == 7 and total > 0 and total < 9000)
	var props: Node = g.get_node_or_null("Cc0Props")
	check("props_placed", props != null and props.get_child_count() >= 16)
	print("BLOQUE7 UNIFICADA5 RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
