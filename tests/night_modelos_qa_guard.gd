extends SceneTree
## Chief/QA guard (Angelo 2026-12-20, foto de referencia): modelos menos
## blocky. La foto pide cabezas redondas con pelo, torsos con ropa y
## extremidades suaves en player Y zombies; zombies normales mas pequenos
## que el player; entradas por puerta/ventana sin atravesar pared solida.
##
## Que mide, por actor (player, walker, runner, brute) y por region
## (head, torso, arms, legs): conteo visible de piezas BoxMesh vs
## redondas (Sphere/Capsule/Cylinder/Torus) vs otras (ArrayMesh/GLB...),
## y la cuota de VOLUMEN (AABB x escala local) que es caja. Falla si la
## caja domina una region (>50% del volumen visible): un detalle voxel
## pequeno no tumba el guard, una cabeza/torso/extremidad-caja si.
## Armas en mano (meta held_item) no cuentan: no son cuerpo.
## El roof boss queda fuera a proposito: es grande y blocky por diseno,
## su escala no se compara contra el player.
##
## Run: godot --headless --path . --fixed-fps 60 \
##        --script res://tests/night_modelos_qa_guard.gd
## Estado en b485b60: FAIL honesto esperado. Los zombies normales ya son
## redondos (visual2), pero el player sigue 100% BoxMesh en las 4
## regiones. Cuando el asiento de modelos redondee al player, este guard
## pasa sin tocar el test.
var fails: Array[String] = []
const BODY_R := 0.24
const BOX_VOLUME_MAX := 0.50
const REGIONS := {
	"head": ["Visual_Head"],
	"torso": ["Visual_Spine"],
	"arms": ["Visual_Arm_L", "Visual_Arm_R", "Visual_Forearm_L",
		"Visual_Forearm_R", "Visual_Hand_L", "Visual_Hand_R"],
	"legs": ["Visual_Leg_L", "Visual_Leg_R", "Visual_Shin_L",
		"Visual_Shin_R", "Visual_Foot_L", "Visual_Foot_R"],
}

func check(n: String, c: bool) -> void:
	print("NMQA ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func clear_actors(g) -> void:
	for a in g.wave_actors:
		g.clear_entry_mound(a)
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()

## True si el nodo o un ancestro hasta el mount es un arma en mano.
func is_held(node: Node, mount: Node) -> bool:
	var n: Node = node
	while n != null and n != mount:
		if n.has_meta("held_item"):
			return true
		n = n.get_parent()
	return false

func piece_volume(mesh: Mesh, basis: Basis) -> float:
	var s := mesh.get_aabb().size
	return absf(s.x * s.y * s.z * basis.determinant())

func classify(mesh: Mesh) -> String:
	if mesh is BoxMesh:
		return "box"
	if mesh is SphereMesh or mesh is CapsuleMesh or mesh is CylinderMesh \
			or mesh is TorusMesh:
		return "rounded"
	return "other"

## Conteo + volumen visible por clase en una region del actor.
func region_stats(actor: Node3D, mounts: Array) -> Dictionary:
	var counts := {"box": 0, "rounded": 0, "other": 0}
	var volumes := {"box": 0.0, "rounded": 0.0, "other": 0.0}
	var rig := actor.get_node_or_null("CharacterSkeleton")
	if rig == null:
		return {"counts": counts, "volumes": volumes, "mounts_found": 0}
	var found := 0
	for mount_name in mounts:
		var mount := rig.get_node_or_null(mount_name)
		if mount == null:
			continue
		found += 1
		for node in mount.find_children("*", "GeometryInstance3D", true, false):
			var geo := node as GeometryInstance3D
			if not geo.is_visible_in_tree() or is_held(geo, mount):
				continue
			if geo is MeshInstance3D:
				var mi := geo as MeshInstance3D
				if mi.mesh == null:
					continue
				var kind := classify(mi.mesh)
				counts[kind] += 1
				volumes[kind] += piece_volume(mi.mesh, mi.transform.basis)
			elif geo is MultiMeshInstance3D:
				var batch := geo as MultiMeshInstance3D
				if batch.multimesh == null or batch.multimesh.mesh == null:
					continue
				var kind := classify(batch.multimesh.mesh)
				var n := batch.multimesh.instance_count
				if batch.multimesh.visible_instance_count >= 0:
					n = mini(n, batch.multimesh.visible_instance_count)
				for i in range(n):
					counts[kind] += 1
					volumes[kind] += piece_volume(batch.multimesh.mesh,
						batch.multimesh.get_instance_transform(i).basis)
	return {"counts": counts, "volumes": volumes, "mounts_found": found}

## Revisa las 4 regiones de un actor; devuelve cuantas dominan en caja.
func audit_actor(label: String, actor: Node3D) -> int:
	var box_regions := 0
	for region in REGIONS:
		var stats := region_stats(actor, REGIONS[region])
		var counts: Dictionary = stats["counts"]
		var volumes: Dictionary = stats["volumes"]
		var total: float = volumes["box"] + volumes["rounded"] + volumes["other"]
		var share := float(volumes["box"]) / total if total > 0.0 else 1.0
		print("NMQA ", label, "/", region,
			" box=", counts["box"], " rounded=", counts["rounded"],
			" other=", counts["other"],
			" box_volume_share=", snappedf(share, 0.001))
		check(label + "_" + region + "_mounts_present",
			int(stats["mounts_found"]) == REGIONS[region].size())
		check(label + "_" + region + "_has_visible_mesh", total > 0.0)
		var dominated := share > BOX_VOLUME_MAX
		if dominated:
			box_regions += 1
		check(label + "_" + region + "_not_box_dominant", not dominated)
	return box_regions

func segment_hits_solid(g, a: Vector3, b: Vector3, s: float) -> bool:
	for h in [0.05, 0.71, 1.30]:
		var pa := Vector3(a.x, a.y + h * s, a.z)
		var pb := Vector3(b.x, b.y + h * s, b.z)
		for raw in g.map_boxes:
			var body := AABB(raw.position - Vector3(BODY_R, 0, BODY_R),
				raw.size + Vector3(BODY_R * 2.0, 0, BODY_R * 2.0))
			if body.has_point(pa) or body.intersects_segment(pa, pb) != null:
				return true
	return false

## Camina una entrada real; devuelve [completo, cruzo_solido, pos_final].
func walk_entry(g, actor: Node3D) -> Array:
	var hit := false
	var prev: Vector3 = actor.position
	for i in 900:
		if not actor.has_meta("entering_through"):
			break
		g.process_wave(1.0 / 60.0)
		if segment_hits_solid(g, prev, actor.position, actor.scale.y):
			hit = true
		prev = actor.position
	return [not actor.has_meta("entering_through"), hit, actor.position]

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	# Player tal como spawnea en gameplay (interior del minimarket).
	var player_box_regions := audit_actor("player", g.player)
	var zombie_box_regions := 0
	for kind in ["walker", "runner", "brute"]:
		clear_actors(g)
		g.spawn_wave_actor(kind, Vector3(0, 0, 14), 0)
		var actor: Node3D = g.wave_actors.back()
		zombie_box_regions += audit_actor(kind, actor)
		print("NMQA ", kind, " scale_y=", actor.scale.y,
			" player_scale_y=", g.player.scale.y)
		check(kind + "_smaller_than_player", actor.scale.y < g.player.scale.y)
	# Entradas: puerta y ventana reales + control negativo contra el
	# pilar solido entre puerta y ventana (x=2.32): nunca cruza la pared.
	g.player.position = Vector3(-6, 0, 24)
	clear_actors(g)
	g.entry_cursor = 0
	check("door_spawn", g.spawn_at_entry("walker", 0))
	var door := walk_entry(g, g.wave_actors.back())
	check("door_no_solid_cross", not door[1])
	check("door_completes_inside", door[0] and (door[2] as Vector3).z < g.DOOR_Z - 0.5)
	clear_actors(g)
	g.entry_cursor = 2
	check("window_spawn", g.spawn_at_entry("runner", 0))
	var window := walk_entry(g, g.wave_actors.back())
	check("window_no_solid_cross", not window[1])
	check("window_completes_inside", window[0] and (window[2] as Vector3).z < g.DOOR_Z - 0.5)
	clear_actors(g)
	g.spawn_wave_actor("walker", Vector3(2.32, 0, 10.6), 0)
	var rogue: Node3D = g.wave_actors.back()
	rogue.set_meta("entering_from", Vector3(2.32, 0, 10.6))
	rogue.set_meta("entering_through", Vector3(2.32, 0, 7.9))
	rogue.set_meta("entering_kind", "door")
	var rogue_res := walk_entry(g, rogue)
	check("rogue_never_crosses_solid", not rogue_res[1])
	check("rogue_reroutes_or_stops_outside",
		not rogue.has_meta("entering_through") or rogue.position.z > g.DOOR_Z)
	print("NMQA SUMMARY player_box_regions=", player_box_regions, "/4",
		" zombie_box_regions=", zombie_box_regions, "/12")
	print("NMQA RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
