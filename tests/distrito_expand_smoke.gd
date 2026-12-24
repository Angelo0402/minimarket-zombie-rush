extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var district: Node = g.get_node_or_null("DistritoV3PRUEBA")
	var expand: Node = g.get_node_or_null("DistritoExpandPRUEBA")
	var swarm: Node = g.get_node_or_null("DistritoSwarm")
	var ok: bool = district != null and expand != null and swarm != null
	var lod := 0
	if expand:
		var stack: Array[Node] = [expand]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is GeometryInstance3D and ((n as GeometryInstance3D).visibility_range_end > 0.0 or (n as GeometryInstance3D).visibility_range_begin > 0.0):
				lod += 1
			for c in n.get_children():
				stack.append(c)
	ok = ok and lod >= 20
	if g.player:
		var before: Vector3 = g.player.position
		g.player.position = Vector3(24, 0, 36)
		var side: Vector3 = g.constrain_move(g.player.position, Vector3(28, 0, 36))
		ok = ok and side.x > 25.0
		print("EXPAND_SIDE ", side)
		g.player.position = before
	if swarm:
		for i in range(16):
			swarm._process(0.05)
		var counts: Dictionary = swarm.counts()
		ok = ok and int(counts.rigs) >= 4 and int(counts.packs) >= 4
		print("DISTRITO_EXPAND lod=", lod, " rigs=", counts.rigs, " close=", counts.close, " mid=", counts.mid, " impostors=", counts.impostors, " wave=", g.wave_actors.size())
	print("DISTRITO_EXPAND_SMOKE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
