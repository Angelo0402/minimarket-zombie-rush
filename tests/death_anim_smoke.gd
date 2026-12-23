extends SceneTree
## Death anim PRUEBA: death_front existe en los 5 Operator, se reproduce
## una vez, termina en el piso (AABB baja) y no hace loop.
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
	for id in Chars.OPERATOR_IDS:
		var root := Chars.spawn(id)
		if root == null:
			push_error("FAIL spawn " + id)
			failures += 1
			continue
		get_root().add_child(root)
		await process_frame
		var anim := Chars._find_anim(root)
		var ok: bool = anim != null and anim.has_animation("death_front")
		var dur := anim.get_animation("death_front").length if ok else 0.0
		var loop := anim.get_animation("death_front").loop_mode if ok else -1
		var played := Chars.play(root, "death_front", 0.08)
		if ok:
			anim.advance(dur)
		await process_frame
		var y := _aabb_y(root)
		print("DEATH %s clip=%s dur=%.2f loop=%d played=%s top_y=%.3f" % [id, ok, dur, loop, played, y.y])
		if not ok or not played or dur < 0.8 or loop != Animation.LOOP_NONE:
			failures += 1
		root.queue_free()
		await process_frame
	if failures == 0:
		print("DEATH_ANIM_SMOKE PASS")
	else:
		push_error("DEATH_ANIM_SMOKE FAIL %d" % failures)
	quit(1 if failures > 0 else 0)
