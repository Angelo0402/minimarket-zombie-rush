extends SceneTree
## Operator option PRUEBA: 5 looks spawn, 42 bones, 1.63 m, feet y=0,
## drive maps reload/flinch/walk, operator default, co-op valid.
const Chars := preload("res://characters/angelo/angelo_characters.gd")
const Session := preload("res://coop/coop_session.gd")

func _aabb_y(node: Node) -> Vector2:
	var lo := INF
	var hi := -INF
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var box := mi.get_aabb()
			for i in 8:
				var corner := box.position + Vector3(
					box.size.x if i & 1 else 0.0,
					box.size.y if i & 2 else 0.0,
					box.size.z if i & 4 else 0.0)
				var y := (mi.global_transform * corner).y
				lo = minf(lo, y)
				hi = maxf(hi, y)
		for c in n.get_children():
			stack.append(c)
	return Vector2(lo, hi)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var failures := 0
	if Chars.DEFAULT_ID != "operator_sand" or Chars.PLAYABLE_IDS != Chars.OPERATOR_IDS:
		failures += 1
	for id in Chars.OPERATOR_IDS:
		if not Session.valid_character(id):
			push_error("FAIL coop invalid " + id)
			failures += 1
		var root := Chars.spawn(id)
		if root == null:
			push_error("FAIL spawn " + id)
			failures += 1
			continue
		get_root().add_child(root)
		await process_frame
		var skel := Chars.skeleton_of(root)
		var bones := skel.get_bone_count() if skel != null else 0
		var y := _aabb_y(root)
		var height := y.y - y.x
		var reload := Chars.drive(root, 0.0, false, false, false, true, false)
		var flinch := Chars.drive(root, 0.0, false, false, false, false, true)
		var walk := Chars.drive(root, 1.5, false, false, false, false, false)
		print("OPERATOR %s bones=%d feet_y=%.4f height=%.4f reload=%s flinch=%s walk=%s" % [id, bones, y.x, height, reload, flinch, walk])
		if bones != 42 or absf(height - 1.63) > 0.02 or absf(y.x) > 0.02:
			failures += 1
		if reload != "reload_pistol" or flinch != "flinch_back" or walk != "walk_forward":
			failures += 1
		root.queue_free()
		await process_frame
	Chars.select("operator_sand")
	if Chars.selected_id() != "operator_sand":
		failures += 1
	Chars.select("operator_sand")
	print("OPERATOR_CHARACTER_SMOKE ", "PASS" if failures == 0 else "FAIL %d" % failures)
	quit(0 if failures == 0 else 1)
