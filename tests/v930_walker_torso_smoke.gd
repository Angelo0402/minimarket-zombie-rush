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
			var spine = actor.find_child("Visual_Spine",true,false)
			if not rig or not spine or not rig.scale.is_equal_approx(Vector3.ONE * 0.88):
				print("TORSO FAIL missing live spine or wrong rig scale")
				quit(1)
				return
			for node in spine.find_children("*","MeshInstance3D",true,false):
				if node.name == &"WalkerTorso" and node.mesh is ArrayMesh and node.is_visible_in_tree() and node.get_parent() == spine and old_shirt_absent(spine) and validate_mesh(node.mesh) and wall_bounds_include(rig,spine,node):
					print("TORSO PASS live wave ",game.wave," node=",node.get_path()," size=",node.mesh.get_aabb().size)
					quit(0)
					return
			print("TORSO FAIL no valid visible organic mesh")
			quit(1)
			return
		await process_frame
	print("TORSO FAIL no authored entry in 1500 frames")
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

func wall_bounds_include(rig: Skeleton3D, spine: BoneAttachment3D, node: MeshInstance3D) -> bool:
	var shapes := WallPose.collect_shapes(rig,"Walker")
	var included: AABB = shapes[spine.bone_idx]
	var mesh_bounds: AABB = node.transform * node.mesh.get_aabb()
	return included.grow(0.001).encloses(mesh_bounds)

func old_shirt_absent(spine: Node3D) -> bool:
	for art in spine.get_children():
		if art is GeometryInstance3D and art.is_visible_in_tree() and art.name != &"WalkerTorso":
			return false
	return true
