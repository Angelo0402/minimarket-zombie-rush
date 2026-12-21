extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	create_timer(25.0).timeout.connect(func(): push_error("Hero articulation timed out"); quit(1))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 240:
		if not g.intro_playing and is_instance_valid(g.player):
			break
		await physics_frame
	var rig: Skeleton3D = g.player.get_node_or_null("CharacterSkeleton")
	if not is_instance_valid(rig):
		push_error("No gameplay hero skeleton")
		quit(1)
		return
	var joints: Array[int] = []
	for joint in ["Neck", "Forearm_L", "Forearm_R", "Shin_L", "Shin_R"]:
		joints.append(rig.find_bone(joint))
	var hierarchy: bool = rig.get_bone_count() >= 16 and not joints.has(-1)
	var covered: Dictionary = {}
	var weighted := false
	for node in g.player.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.is_visible_in_tree() or part.mesh == null or part.skin == null or part.get_node_or_null(part.skeleton) != rig:
			continue
		for surface in part.mesh.get_surface_count():
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			var bones = arrays[Mesh.ARRAY_BONES]
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			if bones == null or weights == null or bones.size() != weights.size() or bones.is_empty():
				continue
			weighted = true
			for j in bones.size():
				if weights[j] <= 0.001 or bones[j] >= part.skin.get_bind_count():
					continue
				var bone: int = part.skin.get_bind_bone(bones[j])
				if bone < 0:
					bone = rig.find_bone(part.skin.get_bind_name(bones[j]))
				covered[bone] = true
	var covered_limbs := hierarchy
	for id in joints:
		covered_limbs = covered_limbs and covered.has(id)
	var before: Vector3 = g.player.position
	var pose: Dictionary = {}
	var changed: Dictionary = {}
	for id in joints:
		if id >= 0:
			pose[id] = rig.get_bone_global_pose(id)
	g.stick = Vector2(0.0, -1.0)
	for i in 28:
		await physics_frame
		for id in pose:
			var start: Transform3D = pose[id]
			if not rig.get_bone_global_pose(id).is_equal_approx(start):
				changed[id] = true
	g.stick = Vector2.ZERO
	var animated_limbs := hierarchy
	for id in joints:
		animated_limbs = animated_limbs and changed.has(id)
	var moved: bool = g.player.position.distance_to(before) > 0.2
	var pistol: Node3D = g.pistol_mesh
	var gun_visible := is_instance_valid(pistol) and pistol.is_visible_in_tree() and pistol.global_position.distance_to(g.player.global_position) < 2.5
	var before_aim: float = g.yaw
	g.aim(Vector2(45.0, -30.0))
	for i in 6:
		await physics_frame
	var aimed: bool = not is_equal_approx(before_aim, g.yaw) and pistol.is_visible_in_tree() and pistol.global_position.distance_to(g.player.global_position) < 2.5
	var ammo: int = g.pistol_ammo
	g.fire()
	var fired: bool = g.pistol_ammo == ammo - 1 and pistol.is_visible_in_tree()
	var ok: bool = g.district == 1 and hierarchy and weighted and covered_limbs and animated_limbs and moved and gun_visible and aimed and fired
	print("HERO_ARTICULATION bones=", rig.get_bone_count(), " joints=", joints, " weighted=", weighted, " covered_limbs=", covered_limbs, " animated_limbs=", animated_limbs, " moved=", moved, " gun=", gun_visible, " aimed=", aimed, " fired=", fired, " pass=", ok)
	quit(0 if ok else 1)
