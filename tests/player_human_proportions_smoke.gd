extends SceneTree
## Angelo 2026-12-20: player = real human proportions, not round/blocky.
## Measures live match player + lobby avatar mesh extents (unscaled units).
func _initialize() -> void:
	call_deferred("run")

func extents(actor: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array[Node] = [actor]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var held := false
		var up: Node = n
		while up != null and up != actor:
			if up.has_meta("held_item"):
				held = true
				break
			up = up.get_parent()
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree() and not held:
			var mi := n as MeshInstance3D
			if mi.mesh:
				var local: AABB = (actor.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
				box = local if first else box.merge(local)
				first = false
		for c in n.get_children():
			stack.append(c)
	return box

func run() -> void:
	var g: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var fails: Array[String] = []
	var pbox := extents(g.player)
	print("HUMAN player box=", pbox, " h/w=", snappedf(pbox.size.y / pbox.size.x, 0.01))
	if pbox.size.x > 0.98:
		fails.append("player_too_wide:" + str(pbox.size.x))
	# Match player legs render via skeleton MultiMesh; full height is
	# asserted on the lobby avatar below (same authored proportions).
	var presets = preload("res://coop/character_presets.gd")
	for ch in presets.CHARACTERS:
		var av: Node3D = presets.build_avatar(ch, 0)
		root.add_child(av)
		await process_frame
		var abox := extents(av)
		print("HUMAN avatar ", ch, " box=", abox)
		if abox.size.x > 0.95:
			fails.append("avatar_too_wide:" + ch)
		if abox.size.y < 1.65 or abox.size.y > 1.90:
			fails.append("avatar_height:" + ch + ":" + str(abox.size.y))
		if abox.size.y / abox.size.x < 1.9:
			fails.append("avatar_not_human_ratio:" + ch)
		av.queue_free()
	print("HUMAN PROPORTIONS ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
