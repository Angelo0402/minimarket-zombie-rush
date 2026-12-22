extends SceneTree
## Angelo order: every playable character exactly 1.63 m, feet on y=0,
## same spawn path lobby + gameplay. Zombie10 (1.63 m) same height.
const Chars := preload("res://characters/angelo/angelo_characters.gd")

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
	for id in Chars.IDS:
		var root := Chars.spawn(id)
		if root == null:
			push_error("FAIL spawn " + id)
			failures += 1
			continue
		get_root().add_child(root)
		await process_frame
		var y := _aabb_y(root)
		var height := y.y - y.x
		print("CHAR163 %s scale=%.4f feet_y=%.4f height=%.4f" % [id, root.scale.y, y.x, height])
		if absf(height - 1.63) > 0.01:
			push_error("FAIL %s height=%.4f want 1.63" % [id, height])
			failures += 1
		if absf(y.x) > 0.01:
			push_error("FAIL %s feet_y=%.4f want 0" % [id, y.x])
			failures += 1
		root.queue_free()
	print("CHARACTER_HEIGHT_163_SMOKE ", "PASS" if failures == 0 else "FAIL %d" % failures)
	quit(0 if failures == 0 else 1)
