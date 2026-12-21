extends SceneTree

const WallPose = preload("res://levels/market_wall_pose.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game = current_scene
	for tick in range(1500):
		for actor in game.wave_actors:
			if not actor.has_meta(&"d1_ground_elapsed"):
				continue
			var rig = actor.find_child("CharacterSkeleton",true,false)
			if not rig or not rig.scale.is_equal_approx(Vector3.ONE * 0.88):
				print("ARMS FAIL ordinary rig missing")
				quit(1)
				return
			for side in ["L","R"]:
				var joint = rig.get_node_or_null("Visual_Arm_"+side)
				var valid := false
				if joint is BoneAttachment3D and joint.bone_idx >= 0:
					for part in joint.get_children():
						if part is MeshInstance3D and part.mesh is ArrayMesh and part.is_visible_in_tree():
							if validate_mesh(part.mesh) and wall_bounds_include(rig,joint,part):
								valid = true
				if not valid:
					print("ARMS FAIL attachment ", side)
					quit(1)
					return
			print("ARMS PASS live D1 walker, both visible arm meshes valid and wall-bounded")
			quit(0)
			return
		await process_frame
	print("ARMS FAIL no authored entry in 1500 frames")
	quit(1)

func validate_mesh(mesh: ArrayMesh) -> bool:
	var size := mesh.get_aabb().size
	if not size.is_finite() or minf(size.x,minf(size.y,size.z)) <= 0.04 or size.length() > 2.0:
		return false
	var total := 0
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return false
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if verts.size() != normals.size() or verts.is_empty():
			return false
		for i in verts.size():
			if not verts[i].is_finite() or not normals[i].is_finite() or absf(normals[i].length()-1.0)>0.03:
				return false
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices != null:
			if indices.size()%3 != 0:
				return false
			for index in indices:
				if index < 0 or index >= verts.size():
					return false
		elif verts.size()%3 != 0:
			return false
		total += verts.size()
	return total >= 40

func wall_bounds_include(rig: Skeleton3D, head: BoneAttachment3D, node: MeshInstance3D) -> bool:
	var shapes := WallPose.collect_shapes(rig,"Walker")
	var included: AABB = shapes[head.bone_idx]
	var mesh_bounds: AABB = node.transform * node.mesh.get_aabb()
	return included.grow(0.001).encloses(mesh_bounds)
