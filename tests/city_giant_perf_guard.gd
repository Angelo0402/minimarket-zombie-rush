extends SceneTree
## City giant perf guard (PRUEBA, asiento 6/6 QA PERF, ambiente Muse).
## Meta: ciudad gigante conectada a 60 fps en el Galaxy de Angelo sin cargar
## todo a la vez. Este guard NO toca character/zombies (se excluyen del
## census): mide solo ambiente por zona.
##
## Como funciona hoy (base a6cfcf8, sin modulos city_giant todavia):
##   recorre las 9 zonas actuales (campaign_catalog), instancia cada una,
##   census de ambiente (nodos/draws/meshes/materiales/tris/luces/sombras/
##   colisiones/particulas + hotspot por celda espacial) y exige los techos
##   de abajo. Tambien proyecta que pasaria si TODAS las zonas estuvieran
##   visibles a la vez: esa suma debe caber SOLO via streaming (ventana
##   activa = zona actual + vecina), nunca residente-visible completa.
## Cuando existan modulos city_giant/giant_city/district_stream (.tscn en
## res://levels, res://city o res://districts) el guard los instancia y les
## exige el mismo techo por zona + cobertura de visibility_range (culling/
## LOD) >= 50% de los draws de ambiente. Sin modulos, imprime SPEC_MODE.
##
## Presupuesto 60 fps (renderer Mobile, 1560x720, Galaxy): techos pensados
## como spec de diseno, calibrados contra el census real 2026-12-21 con
## ~25% de headroom sobre la peor zona actual. FPS real en el telefono es
## el gate final; esto solo impide crecimiento silencioso.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/city_giant_perf_guard.gd
const Campaign := preload("res://levels/campaign_catalog.gd")
var fails: Array[String] = []

# Techo por zona activa (una zona residente y visible).
# Techo DURO (falla): peor zona real 2026-12-21 (zone1 Minimarket Street:
# 1489 nodos, 660 draws, 84064 tris, 260 meshes, 164 materiales, 39 luces,
# 561 shadow casters, hotspot 284 draws/75176 tris) + ~20-30% headroom.
# Ojo: shadow_lights=0 hoy, por eso 561 casters no cuestan; si se enciende
# una sombra, el target de casters de abajo pasa a ser el numero que manda.
const ZONE_BUDGET := {
	"env_nodes": 1900,
	"draws": 800,
	"est_tris": 160000,
	"uniq_meshes": 320,
	"uniq_materials": 200,
	"lights": 44,          # omni+spot+directional visibles
	"shadow_lights": 2,    # luces con sombra: lo mas caro en mobile
	"shadow_casters": 700,
	"collision_shapes": 256,
	"particle_amount": 1500,
	"cell_draws": 360,     # hotspot: draws en una celda de 24 m
	"cell_tris": 90000,
}
# TARGET 60 fps (avisa, no falla): a donde debe bajar cada zona de la
# ciudad gigante con streaming+LOD+culling. Zone1 hoy lo viola en draws,
# luces, materiales y casters: es la primera dieta, no una excusa pa subir
# el techo duro.
const ZONE_TARGET := {
	"draws": 450,
	"est_tris": 120000,
	"uniq_materials": 96,
	"lights": 24,
	"shadow_casters": 250,
	"cell_draws": 220,
}
# Techo de frame visible con streaming: ventana activa = zona + vecina.
# La suma de TODAS las zonas visibles a la vez NO debe ser el modelo; si un
# dia cabe entera, este check avisa para revisar la spec, no para relajarla.
const FRAME_BUDGET := {
	"draws": 1500,
	"est_tris": 320000,
	"lights": 84,
	"shadow_lights": 2,
}
const CELL_M := 24.0
const GIANT_DIRS := ["res://levels", "res://city", "res://districts"]
const GIANT_KEYS := ["city_giant", "giant_city", "district_stream", "city_district"]

func check(n: String, c: bool) -> void:
	print("CITYPERF ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func mesh_tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	if mesh is BoxMesh or mesh is PlaneMesh or mesh is QuadMesh or mesh is PrismMesh:
		return 12
	if mesh is SphereMesh:
		var s := mesh as SphereMesh
		return s.radial_segments * maxi(s.rings - 1, 1) * 2
	if mesh is CapsuleMesh:
		var c := mesh as CapsuleMesh
		return c.radial_segments * (c.rings * 2 + 2)
	if mesh is CylinderMesh:
		return (mesh as CylinderMesh).radial_segments * 4
	if mesh is TorusMesh:
		var t := mesh as TorusMesh
		return t.rings * t.ring_segments * 2
	if mesh is ArrayMesh:
		var am := mesh as ArrayMesh
		var tris := 0
		for i in am.get_surface_count():
			var arrays := am.surface_get_arrays(i)
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
				tris += (idx as PackedInt32Array).size() / 3
			else:
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				tris += verts.size() / 3
		return tris
	return 0

func census(scene_root: Node, excluded: Dictionary) -> Dictionary:
	var c := {
		"total_nodes": 0, "env_nodes": 0, "draws": 0, "hidden_draws": 0,
		"batches": 0, "instances": 0, "lights": 0, "omni": 0, "spot": 0,
		"directional": 0, "shadow_lights": 0, "shadow_casters": 0,
		"est_tris": 0, "collision_shapes": 0, "bodies": 0,
		"particle_amount": 0, "labels3d": 0, "csg": 0,
		"vis_range_draws": 0, "meshes": {}, "materials": {}, "cells": {},
	}
	var stack: Array[Node] = [scene_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		c["total_nodes"] = int(c["total_nodes"]) + 1
		if excluded.has(node.get_instance_id()):
			continue  # character/zombies fuera: esto es ambiente
		c["env_nodes"] = int(c["env_nodes"]) + 1
		for child in node.get_children():
			stack.append(child)
		if node is Light3D:
			var li := node as Light3D
			if li.visible:
				c["lights"] = int(c["lights"]) + 1
				if li is OmniLight3D:
					c["omni"] = int(c["omni"]) + 1
				elif li is SpotLight3D:
					c["spot"] = int(c["spot"]) + 1
				elif li is DirectionalLight3D:
					c["directional"] = int(c["directional"]) + 1
				if li.shadow_enabled:
					c["shadow_lights"] = int(c["shadow_lights"]) + 1
		elif node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				(c["meshes"] as Dictionary)[mi.mesh.get_instance_id()] = true
				for i in mi.mesh.get_surface_count():
					var m := mi.get_surface_override_material(i)
					if m == null:
						m = mi.mesh.surface_get_material(i)
					if m != null:
						(c["materials"] as Dictionary)[m.get_instance_id()] = true
			if mi.material_override != null:
				(c["materials"] as Dictionary)[mi.material_override.get_instance_id()] = true
			if mi.visible and mi.mesh != null:
				var tris := mesh_tris(mi.mesh)
				c["draws"] = int(c["draws"]) + 1
				c["est_tris"] = int(c["est_tris"]) + tris
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					c["shadow_casters"] = int(c["shadow_casters"]) + 1
				if mi.visibility_range_end > 0.0:
					c["vis_range_draws"] = int(c["vis_range_draws"]) + 1
				_bucket(c, mi.global_position, tris)
			else:
				c["hidden_draws"] = int(c["hidden_draws"]) + 1
		elif node is MultiMeshInstance3D:
			var mm := node as MultiMeshInstance3D
			if mm.visible and mm.multimesh != null and mm.multimesh.mesh != null:
				var tris := mesh_tris(mm.multimesh.mesh) * mm.multimesh.instance_count
				c["draws"] = int(c["draws"]) + 1
				c["batches"] = int(c["batches"]) + 1
				c["instances"] = int(c["instances"]) + mm.multimesh.instance_count
				c["est_tris"] = int(c["est_tris"]) + tris
				(c["meshes"] as Dictionary)[mm.multimesh.mesh.get_instance_id()] = true
				if mm.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					c["shadow_casters"] = int(c["shadow_casters"]) + 1
				if mm.visibility_range_end > 0.0:
					c["vis_range_draws"] = int(c["vis_range_draws"]) + 1
				_bucket(c, mm.global_position, tris)
		elif node is CollisionShape3D:
			c["collision_shapes"] = int(c["collision_shapes"]) + 1
		elif node is PhysicsBody3D or node is Area3D:
			c["bodies"] = int(c["bodies"]) + 1
		elif node is GPUParticles3D:
			c["particle_amount"] = int(c["particle_amount"]) + (node as GPUParticles3D).amount
		elif node is CPUParticles3D:
			c["particle_amount"] = int(c["particle_amount"]) + (node as CPUParticles3D).amount
		elif node is Label3D:
			c["labels3d"] = int(c["labels3d"]) + 1
		elif node is CSGShape3D:
			c["csg"] = int(c["csg"]) + 1
	# Hotspot de celda.
	var cell_draws := 0
	var cell_tris := 0
	for key in (c["cells"] as Dictionary):
		var cell: Dictionary = (c["cells"] as Dictionary)[key]
		cell_draws = maxi(cell_draws, int(cell["draws"]))
		cell_tris = maxi(cell_tris, int(cell["tris"]))
	c["cell_draws"] = cell_draws
	c["cell_tris"] = cell_tris
	c["uniq_meshes"] = (c["meshes"] as Dictionary).size()
	c["uniq_materials"] = (c["materials"] as Dictionary).size()
	return c

func _bucket(c: Dictionary, pos: Vector3, tris: int) -> void:
	var key := str(floori(pos.x / CELL_M)) + "," + str(floori(pos.z / CELL_M))
	var cells: Dictionary = c["cells"]
	if not cells.has(key):
		cells[key] = {"draws": 0, "tris": 0}
	cells[key]["draws"] = int(cells[key]["draws"]) + 1
	cells[key]["tris"] = int(cells[key]["tris"]) + tris

func report(label: String, c: Dictionary) -> void:
	print("CITYPERF census ", label,
		" env_nodes=", c["env_nodes"], "/", c["total_nodes"],
		" draws=", c["draws"], " hidden=", c["hidden_draws"],
		" batches=", c["batches"], " instances=", c["instances"],
		" uniq_meshes=", c["uniq_meshes"], " uniq_materials=", c["uniq_materials"],
		" est_tris=", c["est_tris"],
		" lights=", c["lights"], " (omni=", c["omni"], " spot=", c["spot"],
		" dir=", c["directional"], " shadow=", c["shadow_lights"], ")",
		" shadow_casters=", c["shadow_casters"],
		" collision_shapes=", c["collision_shapes"], " bodies=", c["bodies"],
		" particles=", c["particle_amount"], " labels3d=", c["labels3d"],
		" csg=", c["csg"], " vis_range_draws=", c["vis_range_draws"],
		" hotspot_cell draws=", c["cell_draws"], " tris=", c["cell_tris"])

func assert_zone_budget(label: String, c: Dictionary) -> void:
	for key in ZONE_BUDGET:
		check(label + "_" + key + "_budget", int(c[key]) <= int(ZONE_BUDGET[key]))
	for key in ZONE_TARGET:
		if int(c[key]) > int(ZONE_TARGET[key]):
			print("CITYPERF WARN ", label, " ", key, "=", c[key],
				" over_60fps_target=", ZONE_TARGET[key])

func excluded_actors(scene_root: Node) -> Dictionary:
	# Ambiente Muse: fuera player y actores de oleada si la escena los expone.
	var excluded := {}
	var player: Variant = scene_root.get("player")
	if player is Node:
		excluded[(player as Node).get_instance_id()] = true
	var actors: Variant = scene_root.get("wave_actors")
	if actors is Array:
		for a in actors:
			if a is Node:
				excluded[(a as Node).get_instance_id()] = true
	return excluded

func census_scene(path: String) -> Dictionary:
	var scene := (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	await process_frame
	var c := census(scene, excluded_actors(scene))
	scene.free()
	await process_frame
	return c

func giant_module_scenes() -> Array[String]:
	var found: Array[String] = []
	for dir_path in GIANT_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for file in dir.get_files():
			var lower := file.to_lower()
			for key in GIANT_KEYS:
				if lower.contains(key):
					print("CITYPERF giant_module_file=", dir_path + "/" + file)
					if lower.ends_with(".tscn"):
						found.append(dir_path + "/" + file)
	return found

func run() -> void:
	# 1) Recorrer zonas actuales: cada distrito es una zona de la ciudad.
	var worst := {}
	var sum_draws := 0
	var sum_tris := 0
	var sum_lights := 0
	for i in range(1, Campaign.LEVELS.size() + 1):
		var label := "zone%d_%s" % [i, Campaign.name_at(i).to_lower().replace(" ", "_")]
		var c := await census_scene(Campaign.path_at(i))
		report(label, c)
		assert_zone_budget(label, c)
		sum_draws += int(c["draws"])
		sum_tris += int(c["est_tris"])
		sum_lights += int(c["lights"])
		for key in ["draws", "est_tris", "lights", "shadow_lights"]:
			worst[key] = maxi(int(worst.get(key, 0)), int(c[key]))
	# 2) Ventana activa con streaming (peor zona + vecina igual de pesada)
	#    debe caber en el techo de frame 60 fps.
	print("CITYPERF projection all_zones_visible draws=", sum_draws,
		" est_tris=", sum_tris, " lights=", sum_lights,
		" active_window_x2 draws=", int(worst["draws"]) * 2,
		" est_tris=", int(worst["est_tris"]) * 2,
		" lights=", int(worst["lights"]) * 2)
	check("active_window_draws_budget", int(worst["draws"]) * 2 <= int(FRAME_BUDGET["draws"]))
	check("active_window_tris_budget", int(worst["est_tris"]) * 2 <= int(FRAME_BUDGET["est_tris"]))
	check("active_window_lights_budget", int(worst["lights"]) * 2 <= int(FRAME_BUDGET["lights"]))
	check("active_window_shadow_lights_budget",
		int(worst["shadow_lights"]) <= int(FRAME_BUDGET["shadow_lights"]))
	# Streaming es obligatorio, no opcional: todo visible a la vez revienta
	# el frame. Si esto deja de cumplirse, revisar spec antes de relajar.
	check("streaming_required_all_visible_exceeds_frame",
		sum_draws > int(FRAME_BUDGET["draws"]) or sum_tris > int(FRAME_BUDGET["est_tris"]))
	# 3) Modulos de ciudad gigante cuando existan: mismo techo por zona +
	#    culling/LOD real (visibility_range) en la mayoria de draws.
	var giant_scenes := giant_module_scenes()
	if giant_scenes.is_empty():
		print("CITYPERF SPEC_MODE no_giant_modules_yet spec=zone+frame_budgets_above")
		check("spec_mode_declared", true)
	else:
		for path in giant_scenes:
			var label := "giant_" + path.get_file().get_basename()
			var c := await census_scene(path)
			report(label, c)
			assert_zone_budget(label, c)
			check(label + "_vis_range_coverage",
				int(c["draws"]) == 0 or int(c["vis_range_draws"]) * 2 >= int(c["draws"]))
	print("CITYPERF RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
