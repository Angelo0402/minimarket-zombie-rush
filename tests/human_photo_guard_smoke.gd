extends SceneTree
## Angelo 2026-12-20/21 (QA/OPT 6/6, PRUEBA): humano real, mismo lobby/juego,
## no redondo/cuadriculado, zombies < player, camara sin traspasar pared.
## Executable regression guard. Measures the match player, every lobby avatar
## character, and walker/runner/brute: proportions (h/w, head vs body/torso),
## BoxMesh + large flat slabs per region, zombie-vs-player standing height,
## shoulder-camera composition, and a draw/tri census ceiling.
## Fails if chibi/boxy comes back (head grows, body widens, h/w drops, a
## BoxMesh appears on a body, slabs multiply) or the census grows silently.
## Thresholds = measured 2026-12-21 on db79a51 + small margin (stylized game
## proportions locked against regression, not an anatomy claim). Galaxy FPS
## still unmeasured; Angelo's phone is the FPS gate, this only caps growth.
##
## MultiMesh note (measured, not assumed): Godot's headless dummy renderer
## discards MultiMesh instance buffers (get_instance_transform() returns
## identity, buffer empty), so overlay instance extents are UNMEASURABLE
## headless. This guard probes that at runtime: with a real renderer it
## measures every visible MultiMesh instance; headless it measures visible
## MeshInstance parts plus the hidden base rig they overlay (same skeleton/
## authored proportions, labeled proxy) and still censuses MultiMesh
## batches/instances/mesh class. Full overlay measurement:
##   xvfb-run -a godot --display-driver x11 --rendering-driver opengl3 \
##     --path . --fixed-fps 60 --script res://tests/human_photo_guard_smoke.gd
## Headless: godot --headless --path . --fixed-fps 60 \
##   --script res://tests/human_photo_guard_smoke.gd
const Presets := preload("res://coop/character_presets.gd")
var fails: Array[String] = []
var mm_readable := false

func check(n: String, c: bool) -> void:
	print("HPHOTO ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func probe_multimesh() -> bool:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	mm.mesh = s
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(0.2, 0.3, 0.4)), Vector3(1, 2, 3)))
	return mm.get_instance_transform(0).origin.is_equal_approx(Vector3(1, 2, 3))

func region_of(node: Node, actor: Node3D) -> String:
	var up: Node = node
	while up != null and up != actor:
		var nm := String(up.name)
		if nm.contains("Head"):
			return "head"
		if nm.contains("Arm") or nm.contains("Forearm") or nm.contains("Hand"):
			return "arms"
		if nm.contains("Leg") or nm.contains("Shin") or nm.contains("Foot"):
			return "legs"
		up = up.get_parent()
	return "torso"

func is_held(node: Node, actor: Node3D) -> bool:
	var up: Node = node
	while up != null and up != actor:
		if up.has_meta("held_item"):
			return true
		up = up.get_parent()
	return false

func under_visual_mount(node: Node, actor: Node3D) -> bool:
	var up: Node = node.get_parent()
	while up != null and up != actor:
		if String(up.name).begins_with("Visual_"):
			return true
		up = up.get_parent()
	return false

func prim_tris(mesh: Mesh) -> int:
	if mesh is BoxMesh:
		return 12
	if mesh is SphereMesh:
		var s := mesh as SphereMesh
		return s.radial_segments * maxi(s.rings - 1, 1) * 2
	if mesh is CapsuleMesh:
		var c := mesh as CapsuleMesh
		return c.radial_segments * (c.rings * 2 + 2)
	if mesh is CylinderMesh:
		return (mesh as CylinderMesh).radial_segments * 4
	if mesh is PrismMesh:
		return 8
	return 0

## Visible parts (held weapons excluded) as actor-local AABBs + region.
## Headless fallback adds hidden base-rig MeshInstances as proxy extents.
func collect(actor: Node3D) -> Dictionary:
	var parts: Array = []
	var draws := 0
	var tris := 0
	var mm_batches := 0
	var mm_instances := 0
	var mm_boxmesh := 0
	var inv := actor.global_transform.affine_inverse()
	var stack: Array[Node] = [actor]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if is_held(n, actor):
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var visible := mi.is_visible_in_tree()
			if visible:
				draws += 1
				tris += prim_tris(mi.mesh)
			elif mm_readable or not under_visual_mount(mi, actor):
				# Real renderer: hidden parts are not on screen. Headless
				# proxy: only the hidden base rig under Visual_* skeleton
				# mounts counts; unposed hidden outfit cosmetics (unit
				# spheres at origin) must not contaminate extents.
				continue
			parts.append({
				"box": (inv * mi.global_transform) * mi.mesh.get_aabb(),
				"region": region_of(mi, actor),
				"boxmesh": mi.mesh is BoxMesh and visible,
				"src": String(mi.name),
				"visible": visible,
			})
		elif n is MultiMeshInstance3D:
			var mm := n as MultiMeshInstance3D
			if mm.multimesh == null or mm.multimesh.mesh == null or not mm.is_visible_in_tree():
				continue
			draws += 1
			mm_batches += 1
			mm_instances += mm.multimesh.instance_count
			tris += prim_tris(mm.multimesh.mesh) * mm.multimesh.instance_count
			if mm.multimesh.mesh is BoxMesh:
				mm_boxmesh += mm.multimesh.instance_count
			if mm_readable:
				var base := inv * mm.global_transform
				for i in mm.multimesh.instance_count:
					parts.append({
						"box": (base * mm.multimesh.get_instance_transform(i)) * mm.multimesh.mesh.get_aabb(),
						"region": region_of(mm, actor),
						"boxmesh": mm.multimesh.mesh is BoxMesh,
						"src": String(mm.name) + "#" + str(i),
					})
	if not mm_readable:
		# Proxy fill only regions with no visible MeshInstance coverage
		# (player legs, whole zombie overlay); hidden extras in covered
		# regions (unposed outfit cosmetics) would contaminate extents.
		var covered := {}
		for p in parts:
			if bool(p.get("visible", true)):
				covered[String(p["region"])] = true
		parts = parts.filter(func(p): return bool(p.get("visible", true)) or not covered.has(String(p["region"])))
	return {"parts": parts, "draws": draws, "tris": tris,
		"mm_batches": mm_batches, "mm_instances": mm_instances, "mm_boxmesh": mm_boxmesh}

func merge_box(parts: Array, region := "") -> AABB:
	var box := AABB()
	var first := true
	for p in parts:
		if region != "" and String(p["region"]) != region:
			continue
		box = p["box"] if first else box.merge(p["box"])
		first = false
	return box

func is_slab(size: Vector3) -> bool:
	# Large flat plate: two big face dims, one thin dim. Small details
	# (eyes, teeth, buckles, patches, soles) never qualify.
	var d := [size.x, size.y, size.z]
	d.sort()
	return d[2] >= 0.34 and d[1] >= 0.24 and d[0] <= 0.10 and d[0] / d[2] <= 0.28

func measure(label: String, actor: Node3D) -> Dictionary:
	var c := collect(actor)
	var parts: Array = c["parts"]
	var total := merge_box(parts)
	var head := merge_box(parts, "head")
	var torso := merge_box(parts, "torso")
	var boxmesh := int(c["mm_boxmesh"])
	var slabs := {}
	for p in parts:
		if bool(p["boxmesh"]):
			boxmesh += 1
		if is_slab((p["box"] as AABB).size):
			var r := String(p["region"])
			slabs[r] = int(slabs.get(r, 0)) + 1
	var m := {
		"label": label, "parts": parts.size(), "draws": c["draws"], "tris": c["tris"],
		"mm_batches": c["mm_batches"], "mm_instances": c["mm_instances"],
		"total": total, "head": head, "torso": torso, "boxmesh": boxmesh, "slabs": slabs,
		"world_top": (total.position.y + total.size.y) * actor.scale.y,
		"world_h": total.size.y * actor.scale.y,
		"hw": total.size.y / maxf(total.size.x, 0.001),
		"head_ratio": head.size.y / maxf(total.size.y, 0.001),
		"head_torso": head.size.x / maxf(torso.size.x, 0.001),
	}
	print("HPHOTO census ", label, " mode=", "real" if mm_readable else "proxy",
		" parts=", m["parts"], " draws=", m["draws"], " est_tris=", m["tris"],
		" mm_batches=", m["mm_batches"], " mm_instances=", m["mm_instances"],
		" box=", total, " head=", head,
		" h/w=", snappedf(m["hw"], 0.01),
		" head_h/total=", snappedf(m["head_ratio"], 0.001),
		" head_w/torso_w=", snappedf(m["head_torso"], 0.001),
		" world_top=", snappedf(m["world_top"], 0.001),
		" world_h=", snappedf(m["world_h"], 0.001),
		" boxmesh=", boxmesh, " slabs=", slabs)
	var sorted_parts := parts.duplicate()
	sorted_parts.sort_custom(func(a, b): return (a["box"] as AABB).get_volume() > (b["box"] as AABB).get_volume())
	for i in mini(3, sorted_parts.size()):
		print("HPHOTO big ", label, " ", sorted_parts[i]["region"], ":", sorted_parts[i]["src"], " ", sorted_parts[i]["box"])
	return m

func slab_total(m: Dictionary) -> int:
	var n := 0
	for r in m["slabs"]:
		n += int(m["slabs"][r])
	return n

func hero_checks(m: Dictionary, hw_min: float, head_max: float) -> void:
	var l := String(m["label"])
	check(l + "_not_chibi_hw", float(m["hw"]) >= hw_min)
	check(l + "_head_not_chibi", float(m["head_ratio"]) <= head_max)
	check(l + "_head_not_wider_than_torso", float(m["head_torso"]) <= 0.95)
	check(l + "_not_wide", (m["total"] as AABB).size.x <= 0.98)
	check(l + "_height_human", (m["total"] as AABB).size.y >= 1.65 and (m["total"] as AABB).size.y <= 1.92)
	check(l + "_no_boxmesh", int(m["boxmesh"]) == 0)
	check(l + "_slabs_minimo", slab_total(m) <= 2 and int(m["slabs"].get("arms", 0)) == 0)
	check(l + "_detail_floor", int(m["parts"]) >= 60)

func run() -> void:
	mm_readable = probe_multimesh()
	print("HPHOTO multimesh_buffer_readable=", mm_readable,
		"" if mm_readable else " WARNING headless dummy: overlay extents proxy-measured, run xvfb command in header for full measurement")
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame

	# Match player (measured db79a51: h/w 1.85, head/total 0.369, draws 55).
	var player := measure("player_match", g.player)
	hero_checks(player, 1.72, 0.40)
	check("player_draws_ceiling", int(player["draws"]) <= 65)
	check("player_tris_ceiling", int(player["tris"]) <= 9000)

	# Lobby avatars: same human as the match (measured h/w 2.0, head 0.352,
	# long-hair heroes 0.39, draws 72). Same standing height/head as player.
	for ch in Presets.CHARACTERS:
		var av: Node3D = Presets.build_avatar(ch, 0)
		root.add_child(av)
		await process_frame
		var m := measure("lobby_" + ch, av)
		hero_checks(m, 1.88, 0.42)
		check("lobby_" + ch + "_draws_ceiling", int(m["draws"]) <= 80)
		check("lobby_" + ch + "_tris_ceiling", int(m["tris"]) <= 9000)
		check("lobby_" + ch + "_same_height_as_match",
			absf(float(m["world_top"]) - float(player["world_top"])) <= 0.07)
		check("lobby_" + ch + "_same_head_as_match",
			absf((m["head"] as AABB).size.x - (player["head"] as AABB).size.x) <= 0.06)
		av.queue_free()
		await process_frame

	# Normal zombies: bulkier than hero but standing top below the player
	# (measured tops walker 1.277 / runner 1.127 / brute 1.385 vs player
	# 1.409; brute box height 1.401 > player 1.368 from hair/feet offset,
	# so standing top is the honest eye-level comparison).
	for kind in ["walker", "runner", "brute"]:
		g.spawn_wave_actor(kind, Vector3(0, 0, 14), 0)
		await process_frame
		var actor: Node3D = g.wave_actors.back()
		var m := measure("zombie_" + kind, actor)
		check(kind + "_scale_below_player", g.zombie_scale(kind) < g.player.scale.y)
		check(kind + "_standing_top_below_player", float(m["world_top"]) < float(player["world_top"]))
		check(kind + "_not_chibi_hw", float(m["hw"]) >= 1.38)
		check(kind + "_head_not_chibi", float(m["head_ratio"]) <= 0.45)
		check(kind + "_head_not_wider_than_torso", float(m["head_torso"]) <= 1.03)
		check(kind + "_no_boxmesh", int(m["boxmesh"]) == 0)
		check(kind + "_slabs_minimo", slab_total(m) <= 2 and int(m["slabs"].get("arms", 0)) == 0)
		check(kind + "_detail_floor", int(m["mm_instances"]) >= 60 if mm_readable else int(m["parts"]) >= 60)
		check(kind + "_draws_ceiling", int(m["draws"]) <= 34)
		check(kind + "_tris_ceiling", int(m["tris"]) <= 13000)

	# Shoulder camera composition at match spawn (measured xvfb 1560x720:
	# hero height 0.319 of screen, center x 0.274; headless viewport is
	# square, 0.414 / 0.191). Hero left of reticle, full body in frame,
	# camera outside every solid map box (no traspasar pared).
	g.move_camera()
	await process_frame
	var vp: Vector2 = root.get_visible_rect().size
	var cam: Camera3D = g.camera
	var pb: AABB = player["total"]
	var feet: Vector3 = g.player.global_transform * Vector3(0, pb.position.y, 0)
	var top: Vector3 = g.player.global_transform * Vector3(0, pb.position.y + pb.size.y, 0)
	var sf := cam.unproject_position(feet)
	var st := cam.unproject_position(top)
	var height_frac := absf(sf.y - st.y) / vp.y
	var center_x := sf.x / vp.x
	print("HPHOTO camera vp=", vp, " pos=", cam.global_position,
		" extension=", snappedf(g.camera_extension, 0.001),
		" height_frac=", snappedf(height_frac, 0.001),
		" center_x_frac=", snappedf(center_x, 0.001),
		" top_frac=", snappedf(st.y / vp.y, 0.001),
		" feet_frac=", snappedf(sf.y / vp.y, 0.001), " fov=", cam.fov)
	check("camera_player_visible", g.player.visible)
	check("camera_boom_not_collapsed", g.camera_extension >= 1.30)
	check("camera_hero_left_of_reticle", center_x >= 0.08 and center_x <= 0.44)
	# Angelo photo composition (2026-12-21): hero left foreground, crown in
	# frame, hip crop (feet below frame) like the reference; far/chibi
	# framing (height ~0.32) must fail this.
	check("camera_hero_height_in_frame", height_frac >= 0.45 and height_frac <= 0.75)
	check("camera_hero_crown_in_frame_hip_crop", st.y / vp.y >= 0.35 and st.y / vp.y <= 0.55 and sf.y / vp.y >= 0.95 and sf.y / vp.y <= 1.15)
	check("camera_fov_shoulder", cam.fov >= 58.0 and cam.fov <= 72.0)
	var cam_in_wall := false
	for wall in g.map_boxes:
		if (wall as AABB).grow(-0.02).has_point(cam.global_position):
			cam_in_wall = true
	check("camera_not_inside_wall", not cam_in_wall)

	print("HPHOTO RESULT mode=", "real" if mm_readable else "proxy-headless", " fails=", fails)
	quit(0 if fails.is_empty() else 1)
