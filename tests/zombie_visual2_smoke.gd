extends SceneTree
## Angelo 2026-12-20 photo PRUEBA: rounded zombie silhouettes/clothing,
## glowing yellow eyes, normal zombies smaller than player, and animated
## door/broken-window entries that never cross a solid wall.
var fails: Array[String] = []
const BODY_R := 0.24

func check(n: String, c: bool) -> void:
	print("ZVIS2 ", n, "=", c)
	if not c: fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func clear_actors(g) -> void:
	for a in g.wave_actors:
		g.clear_entry_mound(a)
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()

func rounded_stats(actor: Node3D) -> Dictionary:
	var shapes := {}
	var instances := 0
	var batches := 0
	for node in actor.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := node as MultiMeshInstance3D
		if not batch.name.begins_with("ZombieRounded_"):
			continue
		batches += 1
		shapes[batch.multimesh.mesh.get_class()] = true
		instances += batch.multimesh.instance_count
	return {"shapes": shapes, "instances": instances, "batches": batches}

func spine_width(actor: Node3D) -> float:
	var spine := actor.get_node("CharacterSkeleton/Visual_Spine")
	var bounds := AABB()
	for node in spine.get_children():
		if node is MultiMeshInstance3D and node.name.begins_with("ZombieRounded_"):
			var batch := node as MultiMeshInstance3D
			for i in range(batch.multimesh.instance_count):
				var b: AABB = batch.multimesh.get_instance_transform(i) * batch.multimesh.mesh.get_aabb()
				bounds = bounds.merge(b) if bounds.has_volume() else b
	return bounds.size.x * actor.scale.x

func segment_hits_solid(g, a: Vector3, b: Vector3, s: float) -> bool:
	for h in [0.05, 0.71, 1.30]:
		var pa := Vector3(a.x, a.y + h * s, a.z)
		var pb := Vector3(b.x, b.y + h * s, b.z)
		for raw in g.map_boxes:
			var body := AABB(raw.position - Vector3(BODY_R, 0, BODY_R),
				raw.size + Vector3(BODY_R * 2.0, 0, BODY_R * 2.0))
			if body.has_point(pa) or body.intersects_segment(pa, pb) != null:
				return true
	return false

func walk_entry(g, actor: Node3D) -> Array:
	var hit := false
	var prev: Vector3 = actor.position
	var max_y := actor.position.y
	for i in 900:
		if not actor.has_meta("entering_through"):
			break
		g.process_wave(1.0 / 60.0)
		max_y = maxf(max_y, actor.position.y)
		if segment_hits_solid(g, prev, actor.position, actor.scale.y):
			hit = true
		prev = actor.position
	return [not actor.has_meta("entering_through"), hit, actor.position, max_y]

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.player.position = Vector3(-6, 0, 24)
	var expected_cloth := {"walker": "#315f9e", "runner": "#e8641e", "brute": "#71358f"}
	var widths := {}
	for kind in ["walker", "runner", "brute"]:
		clear_actors(g)
		g.spawn_wave_actor(kind, Vector3(0, 0, 14), 0)
		var actor: Node3D = g.wave_actors.back()
		var stats := rounded_stats(actor)
		widths[kind] = spine_width(actor)
		var visible_boxes := 0
		for node in actor.find_children("*", "MeshInstance3D", true, false):
			var mesh_node := node as MeshInstance3D
			if mesh_node.visible and mesh_node.mesh is BoxMesh:
				visible_boxes += 1
		check(kind + "_profile", String(actor.get_meta("visual2_profile", "")) == kind)
		check(kind + "_rounded_parts", int(actor.get_meta("visual2_rounded_parts", 0)) >= 75 and int(stats["instances"]) >= 75)
		check(kind + "_rounded_batches", int(stats["batches"]) >= 12)
		check(kind + "_sphere_capsule_cylinder", stats["shapes"].has("SphereMesh") and stats["shapes"].has("CapsuleMesh") and stats["shapes"].has("CylinderMesh"))
		check(kind + "_no_visible_square_base", visible_boxes == 0)
		check(kind + "_clothing_color", String(actor.get_meta("visual2_cloth_color", "")) == expected_cloth[kind])
		check(kind + "_smaller_than_player", actor.scale.y < g.player.scale.y)
		var eyes := actor.get_node_or_null("CharacterSkeleton/Visual_Head/ZombieYellowEyes") as MultiMeshInstance3D
		var eye_material := eyes.material_override as StandardMaterial3D if eyes != null else null
		check(kind + "_yellow_glowing_eyes", eyes != null and eyes.multimesh.instance_count == 2 and eye_material != null and eye_material.albedo_color.is_equal_approx(Color("#ffd91f")) and eye_material.emission_enabled and eye_material.emission_energy_multiplier > 1.0)
	check("brute_widest_silhouette", widths["brute"] > widths["walker"] and widths["walker"] > widths["runner"])
	check("scale_order", g.zombie_scale("runner") < g.zombie_scale("walker") and g.zombie_scale("walker") < g.zombie_scale("brute") and g.zombie_scale("brute") < g.player.scale.y)
	# Door entry: walker crosses the real opening and ends inside.
	clear_actors(g)
	g.entry_cursor = 0
	check("door_spawn", g.spawn_at_entry("walker", 0))
	var actor: Node3D = g.wave_actors.back()
	var door := walk_entry(g, actor)
	check("door_no_solid_cross", not door[1])
	check("door_completes_inside", door[0] and (door[2] as Vector3).z < g.DOOR_Z - 0.5)
	# Broken-window entry: runner climbs through the real wall opening.
	clear_actors(g)
	g.entry_cursor = 2
	check("window_spawn", g.spawn_at_entry("runner", 0))
	actor = g.wave_actors.back()
	check("window_kind", String(actor.get_meta("entering_kind")) == "window")
	var window := walk_entry(g, actor)
	check("window_no_solid_cross", not window[1])
	check("window_climb_arc", float(window[3]) > 0.25)
	check("window_completes_inside", window[0] and (window[2] as Vector3).z < g.DOOR_Z - 0.5)
	print("ZVIS2 RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
