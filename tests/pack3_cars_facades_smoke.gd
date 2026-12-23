extends SceneTree
## MASTER PROMPT smoke: Pack3 cars in real slots + alarm optics + facades.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var ok: bool = g.cars.size() == 4
	var names: Array[String] = []
	for car in g.cars:
		var node: Node3D = car.node
		var aabb := AABB()
		var first := true
		var optics := 0
		var stack: Array[Node] = [node]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				if mi.name.contains("_Optics_"):
					optics += 1
				var world_aabb: AABB = mi.global_transform * mi.get_aabb()
				aabb = world_aabb if first else aabb.merge(world_aabb)
				first = false
			for c in n.get_children():
				stack.append(c)
		names.append("%s dims=%s optics=%d" % [node.kind, str(aabb.size.snapped(Vector3(0.01, 0.01, 0.01))), optics])
		# Real scale inside the existing footprint (2.0 m wide), wheels on ground.
		ok = ok and optics >= 1 and aabb.size.x > 1.7 and aabb.size.x < 2.15
		ok = ok and aabb.size.z > 4.1 and aabb.size.z < 5.2
		ok = ok and aabb.position.y > -0.06 and aabb.position.y < 0.10
		ok = ok and aabb.size.y > 1.1 and aabb.size.y < 1.85
	# Alarm: real trigger path, optics emission blinks, horn plays.
	g.trigger_alarm(1)
	ok = ok and g.alarm_car == 1 and g.cars[1].horn.playing
	var car_node: Node3D = g.cars[1].node
	car_node._t = 0.10
	car_node._process(0.01)
	var lit := false
	var stack2: Array[Node] = [car_node]
	while not stack2.is_empty():
		var n2: Node = stack2.pop_back()
		if n2 is MeshInstance3D and n2.name.contains("_Optics_"):
			var om := (n2 as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
			lit = lit or (om != null and om.emission_energy_multiplier > 2.0)
		for c2 in n2.get_children():
			stack2.append(c2)
	print("lit=", lit, " alarm=", g.alarm_car)
	ok = ok and lit
	g.stop_alarm()
	# Facades: one batched node, 2 draws, clear of walkway z>=9.07.
	var facades: Node = g.get_node_or_null("MuseFacadesPRUEBA")
	ok = ok and facades != null and facades.get_child_count() == 2
	if facades:
		for child in facades.get_children():
			var fa: AABB = (child as MeshInstance3D).get_aabb()
			ok = ok and fa.end.z < 9.07 and fa.size.y > 4.0
	print("PACK3 cars: ", names, " facades=", facades != null)
	print("PASS: pack3 cars real scale+optics alarm, facades batched clear" if ok else "FAIL: pack3/facades")
	quit(0 if ok else 1)
