extends SceneTree
## Muse original zombies contract: GLB loads, 23 bones, 14 clips, sane height.
const PATHS := ["res://art/zombies/muse/cajero_nocturno.glb",
	"res://art/zombies/muse/repartidora_freezer.glb"]
const CLIPS := ["Idle", "Walk", "Run", "Attack", "Hit", "Death", "Crawl", "Rise", "Grab", "Barricade", "Scream", "Crawler", "WindowClimb", "GroundRise"]

func _initialize() -> void:
	run.call_deferred()

func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for c in node.get_children():
		var hit := _find(c, type)
		if hit != null:
			return hit
	return null

func run() -> void:
	var ok := true
	for path in PATHS:
		var scene := load(path) as PackedScene
		if scene == null:
			print("MUSE_ZOMBIE ", path, " LOAD_FAIL")
			ok = false
			continue
		var inst := scene.instantiate()
		root.add_child(inst)
		await process_frame
		var skel := _find(inst, "Skeleton3D") as Skeleton3D
		var player := _find(inst, "AnimationPlayer") as AnimationPlayer
		var bones := skel.get_bone_count() if skel != null else -1
		var clips: Array = []
		if player != null:
			for c in CLIPS:
				if player.has_animation(c):
					clips.append(c)
		var aabb := AABB()
		var first := true
		var meshes := 0
		var surfaces := 0
		var stack: Array = [inst]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children():
				stack.append(c)
			if n is MeshInstance3D:
				meshes += 1
				if (n as MeshInstance3D).mesh != null:
					surfaces += (n as MeshInstance3D).mesh.get_surface_count()
				var box: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
				aabb = box if first else aabb.merge(box)
				first = false
		var height := aabb.size.y
		# Animation gates: Walk loop seam closed, Attack hand reaches forward
		# (+Z actor forward, world space so the GLB root yaw counts).
		var seam := 9.9
		var hand_z := 9.9
		if player != null and skel != null and player.has_animation("Walk"):
			var foot := skel.find_bone("foot_L")
			player.play("Walk"); player.seek(0.0, true)
			var p0: Vector3 = skel.get_bone_global_pose(foot).origin
			player.seek(player.get_animation("Walk").length, true)
			seam = p0.distance_to(skel.get_bone_global_pose(foot).origin)
			player.play("Attack"); player.seek(13.0 / 24.0, true)
			hand_z = (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand_L")).origin).z
			player.stop()
		var good := bones == 23 and clips.size() == 14 and height > 1.2 and height < 1.9 \
			and meshes <= 2 and surfaces <= 2 and seam < 0.02 and hand_z > 0.35
		ok = ok and good
		print("MUSE_ZOMBIE ", path.get_file(), " bones=", bones, " clips=", clips,
			" meshes=", meshes, " surfaces=", surfaces,
			" height=", snappedf(height, 0.01), " seam=", snappedf(seam, 0.001),
			" hand_z=", snappedf(hand_z, 0.01), " pass=", good)
		inst.queue_free()
		await process_frame
	print("MUSE_ZOMBIES pass=", ok)
	quit(0 if ok else 1)
