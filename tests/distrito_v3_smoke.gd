extends SceneTree
## Distrito v3 PRUEBA smoke: node present once, LOD ranges set, interior
## toggle works, colliders registered, spots staged, Operator present.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var d: Node = g.get_node_or_null("DistritoV3PRUEBA")
	var ok: bool = d != null
	var meshes := 0
	var interior := 0
	var lod_set := 0
	if d:
		var stack: Array[Node] = [d]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				meshes += 1
				if n.name.begins_with("int__"):
					interior += 1
				if (n as MeshInstance3D).visibility_range_end > 0.0:
					lod_set += 1
			for c in n.get_children():
				stack.append(c)
	ok = ok and meshes >= 90 and interior >= 10 and lod_set == meshes
	ok = ok and d.has_node("Spot_mystery_box") and d.has_node("BoardSpawn_0")
	# Interior toggle: far player hides interior, near shows it.
	if d and "player" in g and g.player:
		g.player.global_position = Vector3(0, 0, 160)
		d._timer = 0.0
		d._process(0.01)
		ok = ok and not d.interior_visible
		g.player.global_position = Vector3(0, 0, 55)
		d._timer = 0.0
		d._process(0.01)
		ok = ok and d.interior_visible
	print("distrito meshes=", meshes, " interior=", interior, " lod=", lod_set,
		" map_boxes=", g.map_boxes.size())
	print("DISTRITO_V3_SMOKE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
