extends SceneTree
## Night modelos arte PRUEBA: player/zombies/avatar rounded (no visible
## BoxMesh on bodies), 15 bones, node names, preset colors, scales kept.
var fails: Array[String] = []

func check(n: String, c: bool) -> void:
	print("MODELOS ", n, "=", c)
	if not c: fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func body_stats(actor: Node3D) -> Dictionary:
	var boxes := 0
	var shapes := {}
	var parts := 0
	for node in actor.find_children("*", "GeometryInstance3D", true, false):
		var n := node as GeometryInstance3D
		if not n.is_visible_in_tree():
			continue
		var held := false
		var up: Node = n
		while up != null and up != actor:
			if up.has_meta("held_item"):
				held = true
				break
			up = up.get_parent()
		if held:
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh is BoxMesh:
				boxes += 1
			elif mi.mesh != null:
				shapes[mi.mesh.get_class()] = true
				parts += 1
		elif n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null:
				if mm.mesh is BoxMesh:
					boxes += mm.instance_count
				else:
					shapes[mm.mesh.get_class()] = true
					parts += mm.instance_count
	return {"boxes": boxes, "shapes": shapes, "parts": parts}

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var player: Node3D = g.player
	# Local user:// may hold a manual wardrobe look (other seat); force the
	# authored auto outfit so this test measures the model builders.
	var wf := player.get_node_or_null("WardrobeFit")
	if wf != null and wf.has_method("apply"):
		wf.apply(preload("res://wardrobe/wardrobe_profile.gd").defaults())
	await process_frame
	check("player_scale_078", is_equal_approx(player.scale.y, 0.78))
	var rig := player.get_node("CharacterSkeleton") as Skeleton3D
	check("player_15_bones", rig.get_bone_count() == 15)
	for joint in ["Visual_Head", "Visual_Spine", "Visual_Arm_L", "Visual_Forearm_R", "Visual_Hand_L", "Visual_Leg_R", "Visual_Shin_L", "Visual_Foot_R"]:
		check("player_joint_" + joint, rig.get_node_or_null(joint) != null)
	var ps := body_stats(player)
	print("MODELOS player_stats=", ps)
	check("player_no_visible_boxmesh", int(ps["boxes"]) == 0)
	check("player_sphere_capsule_cylinder", ps["shapes"].has("SphereMesh") and ps["shapes"].has("CapsuleMesh") and ps["shapes"].has("CylinderMesh"))
	check("player_many_rounded_parts", int(ps["parts"]) >= 60)
	check("player_profile_meta", String(player.get_meta("modelos_arte_profile", "")) == "player_rounded")
	# Head must not be a giant square blocking the shoulder camera.
	var head := rig.get_node("Visual_Head") as Node3D
	var head_w := 0.0
	for node in head.get_children():
		if node is MeshInstance3D and node.is_visible_in_tree():
			head_w = maxf(head_w, absf(node.position.x) * 2.0 + node.scale.x)
	check("player_head_not_giant", head_w > 0.4 and head_w < 0.68)
	for kind in ["walker", "runner", "brute"]:
		g.spawn_wave_actor(kind, Vector3(0, 0, 14), 0)
		var actor: Node3D = g.wave_actors.back()
		var zs := body_stats(actor)
		print("MODELOS ", kind, "_stats=", zs, " scale=", actor.scale.y)
		check(kind + "_no_visible_boxmesh", int(zs["boxes"]) == 0)
		check(kind + "_smaller_than_player", actor.scale.y < player.scale.y)
		check(kind + "_15_bones", (actor.get_node("CharacterSkeleton") as Skeleton3D).get_bone_count() == 15)
		g.clear_entry_mound(actor)
		actor.queue_free()
		g.wave_actors.clear()
	# Lobby avatars: every character/preset rounded, same scale/names.
	var Presets = preload("res://coop/character_presets.gd")
	for ch in Presets.CHARACTERS:
		for i in range(5):
			var av: Node3D = Presets.build_avatar(ch, i)
			root.add_child(av)
			var avs := body_stats(av)
			check("avatar_%s_%d_rounded" % [ch, i], int(avs["boxes"]) == 0 and int(avs["parts"]) >= 50)
			check("avatar_%s_%d_scale" % [ch, i], is_equal_approx(av.scale.y, Presets.AVATAR_SCALE))
			check("avatar_%s_%d_bones" % [ch, i], (av.get_node("CharacterSkeleton") as Skeleton3D).get_bone_count() == 15)
			av.queue_free()
	print("MODELOS RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
