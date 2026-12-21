extends SceneTree
## Model perf guard (PRUEBA, asiento Optimizacion 60fps): census + budgets
## for avatar + zombies so rounder/less-blocky models cannot silently kill
## Galaxy FPS. Counts nodes, visible draw items, MultiMesh batches/instances,
## unique meshes/materials, lights, shadow casters and estimated triangles.
## Also asserts resource sharing: a second zombie of the same kind and a
## second lobby avatar must reuse the same mesh/material resources instead
## of allocating new ones per spawn.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/model_perf_guard_smoke.gd
const Presets := preload("res://coop/character_presets.gd")
var fails: Array[String] = []

# Budgets: round-model census measured 2026-12-20 night (player 127 draws/
# 21936 tris incl. weapons+outfit layers, avatar 72/7684, zombie ~28/11k)
# + small headroom. Galaxy FPS still UNMEASURED: these caps only stop silent
# growth; Angelo phone is the FPS gate. Segment diet 12/6 keeps tris ~half
# of the first round pass (39080 -> 21936 player).
const BUDGET := {
	"player_draws": 140,
	"player_tris": 26000,
	"zombie_draws": 40,
	"zombie_tris": 26000,
	"avatar_draws": 80,
	"avatar_tris": 10000,
}
# Mobile radial-segment caps for rounded primitive parts.
const MAX_RADIAL := 16
const MAX_RINGS := 8

func check(n: String, c: bool) -> void:
	print("MPERF ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	call_deferred("run")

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
		var y := mesh as CylinderMesh
		return y.radial_segments * 4
	return 0

func census(actor: Node3D) -> Dictionary:
	var nodes := 0
	var draws := 0
	var hidden := 0
	var batches := 0
	var instances := 0
	var lights := 0
	var shadow_casters := 0
	var tris := 0
	var meshes := {}
	var materials := {}
	var max_radial := 0
	var max_rings := 0
	var stack: Array[Node] = [actor]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		nodes += 1
		for child in node.get_children():
			stack.append(child)
		if node is Light3D:
			lights += 1
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				meshes[mi.mesh.get_instance_id()] = true
			if mi.material_override != null:
				materials[mi.material_override.get_instance_id()] = true
			if mi.visible:
				draws += 1
				tris += prim_tris(mi.mesh)
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_casters += 1
			else:
				hidden += 1
		elif node is MultiMeshInstance3D:
			var mm := node as MultiMeshInstance3D
			if mm.material_override != null:
				materials[mm.material_override.get_instance_id()] = true
			if mm.visible and mm.multimesh != null and mm.multimesh.mesh != null:
				draws += 1
				batches += 1
				instances += mm.multimesh.instance_count
				meshes[mm.multimesh.mesh.get_instance_id()] = true
				tris += prim_tris(mm.multimesh.mesh) * mm.multimesh.instance_count
				if mm.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_casters += 1
				var pm := mm.multimesh.mesh
				if pm is SphereMesh:
					max_radial = maxi(max_radial, (pm as SphereMesh).radial_segments)
					max_rings = maxi(max_rings, (pm as SphereMesh).rings)
				elif pm is CapsuleMesh:
					max_radial = maxi(max_radial, (pm as CapsuleMesh).radial_segments)
					max_rings = maxi(max_rings, (pm as CapsuleMesh).rings)
				elif pm is CylinderMesh:
					max_radial = maxi(max_radial, (pm as CylinderMesh).radial_segments)
	return {
		"nodes": nodes, "draws": draws, "hidden": hidden, "batches": batches,
		"instances": instances, "lights": lights, "shadow": shadow_casters,
		"tris": tris, "meshes": meshes.size(), "materials": materials.size(),
		"max_radial": max_radial, "max_rings": max_rings,
		"mesh_ids": meshes, "material_ids": materials,
	}

func report(label: String, c: Dictionary) -> void:
	print("MPERF census ", label,
		" nodes=", c["nodes"], " draws=", c["draws"], " hidden=", c["hidden"],
		" batches=", c["batches"], " instances=", c["instances"],
		" uniq_meshes=", c["meshes"], " uniq_materials=", c["materials"],
		" lights=", c["lights"], " shadow_casters=", c["shadow"],
		" est_tris=", c["tris"], " max_radial=", c["max_radial"],
		" max_rings=", c["max_rings"])

func shared_ids(a: Dictionary, b: Dictionary, key: String) -> int:
	var n := 0
	for id in b[key]:
		if a[key].has(id):
			n += 1
	return n

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame

	# In-game avatar (player, includes held weapons).
	var pc := census(g.player)
	report("player", pc)
	check("player_draws_budget", int(pc["draws"]) <= BUDGET["player_draws"])
	check("player_tris_budget", int(pc["tris"]) <= BUDGET["player_tris"])
	check("player_no_lights", int(pc["lights"]) == 0)

	# Zombies: one of each kind, then a second walker for sharing.
	var zombie_census := {}
	for kind in ["walker", "runner", "brute"]:
		g.spawn_wave_actor(kind, Vector3(0, 0, 14), 0)
		var actor: Node3D = g.wave_actors.back()
		var c := census(actor)
		zombie_census[kind] = c
		report("zombie_" + kind, c)
		check(kind + "_draws_budget", int(c["draws"]) <= BUDGET["zombie_draws"])
		check(kind + "_tris_budget", int(c["tris"]) <= BUDGET["zombie_tris"])
		check(kind + "_no_lights", int(c["lights"]) == 0)
		check(kind + "_no_shadow_casters", int(c["shadow"]) == 0)
		check(kind + "_radial_cap", int(c["max_radial"]) <= MAX_RADIAL and int(c["max_rings"]) <= MAX_RINGS)
	g.spawn_wave_actor("walker", Vector3(2, 0, 14), 0)
	var walker2 := census(g.wave_actors.back())
	report("zombie_walker_2", walker2)
	# Every mesh/material of the second walker already existed on the first:
	# spawning must not allocate new model resources.
	check("walker2_meshes_shared",
		shared_ids(zombie_census["walker"], walker2, "mesh_ids") == int(walker2["meshes"]))
	check("walker2_materials_shared",
		shared_ids(zombie_census["walker"], walker2, "material_ids") == int(walker2["materials"]))

	# Lobby avatar x2 (same preset): second build reuses all resources.
	var av1: Node3D = Presets.build_avatar("hero_a", 1)
	root.add_child(av1)
	var av2: Node3D = Presets.build_avatar("hero_a", 1)
	root.add_child(av2)
	var ac1 := census(av1)
	var ac2 := census(av2)
	report("lobby_avatar", ac1)
	check("avatar_draws_budget", int(ac1["draws"]) <= BUDGET["avatar_draws"])
	check("avatar_tris_budget", int(ac1["tris"]) <= BUDGET["avatar_tris"])
	check("avatar_no_lights", int(ac1["lights"]) == 0)
	check("avatar_no_shadow_casters", int(ac1["shadow"]) == 0)
	check("avatar2_meshes_shared",
		shared_ids(ac1, ac2, "mesh_ids") == int(ac2["meshes"]))
	check("avatar2_materials_shared",
		shared_ids(ac1, ac2, "material_ids") == int(ac2["materials"]))

	print("MPERF RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
