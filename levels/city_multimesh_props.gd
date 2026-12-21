extends Node3D
## Mundo gigante PRUEBA (asiento 3/6 MULTIMESH): ciudad lejana de fondo.
## Edificios / ventanas / postes / carros lejanos, cada tipo en UN
## MultiMeshInstance3D = 1 draw call por tipo (4 en total), sin importar
## cuantas instancias haya. Color por instancia (use_colors), sin luces
## nuevas (ventanas y farolas brillan por material unshaded, no por luz),
## sin fisica ni colision: es escenografia lejana, no gameplay.
## Determinista por seed. No toca character ni zombies.
##
## Uso (cuando integracion lo conecte):
##   var CityProps := preload("res://levels/city_multimesh_props.gd")
##   var city := CityProps.build(self)            # anillo alrededor del origen
##   var city2 := CityProps.build(self, 7, Vector3(0, 0, 120))
##   print(CityProps.counts(city))               # instancias y draws

const TYPE_BUILDINGS := "buildings"
const TYPE_WINDOWS := "windows"
const TYPE_POLES := "poles"
const TYPE_CARS := "cars"
const TYPES: Array[String] = [TYPE_BUILDINGS, TYPE_WINDOWS, TYPE_POLES, TYPE_CARS]

# Anillo de ciudad: nada dentro de INNER (zona jugable), fondo hasta OUTER.
const INNER_RADIUS := 58.0
const OUTER_RADIUS := 190.0
const BLOCK := 26.0        # manzana + calle
const LOT := 11.0          # paso de lote dentro de la manzana

const BUILDING_TONES: Array[Color] = [
	Color("#2b3242"), Color("#333a4a"), Color("#3a3f4d"), Color("#2e3548"),
	Color("#403a3a"), Color("#35424a"), Color("#2a2f3d"), Color("#454050"),
]
const WINDOW_LIT: Array[Color] = [
	Color("#ffd9a0"), Color("#ffc978"), Color("#fff0c8"), Color("#bfe0ff"),
]
const WINDOW_DARK := Color("#141a26")
const POLE_TONE := Color("#232833")
const LAMP_TONE := Color("#ffe2b0")
const CAR_TONES: Array[Color] = [
	Color("#5a2e2e"), Color("#2e3d5a"), Color("#4a4d52"), Color("#6b6f75"),
	Color("#2e4a3d"), Color("#54452e"), Color("#3d2e4a"), Color("#707880"),
]


static func build(parent: Node3D, seed_value: int = 20261221, center := Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	root.name = "CityMultimeshProps"
	root.position = center
	parent.add_child(root)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var buildings: Array = []  # [Transform3D, Color]
	var windows: Array = []
	var poles: Array = []
	var cars: Array = []

	var steps := int(OUTER_RADIUS / BLOCK)
	for bx in range(-steps, steps + 1):
		for bz in range(-steps, steps + 1):
			var block_center := Vector3(bx * BLOCK, 0.0, bz * BLOCK)
			var dist := Vector2(block_center.x, block_center.z).length()
			if dist < INNER_RADIUS or dist > OUTER_RADIUS:
				continue
			# 2x2 lotes por manzana; la calle queda libre entre manzanas.
			for lx in [-0.5, 0.5]:
				for lz in [-0.5, 0.5]:
					if rng.randf() < 0.16:
						continue  # solar vacio / parking
					var lot := block_center + Vector3(lx * LOT, 0.0, lz * LOT)
					_add_building(rng, lot, buildings, windows)
			# Postes en las esquinas de la manzana + farola (instancia ventana).
			for corner in [Vector3(-1, 0, -1), Vector3(1, 0, 1)]:
				var at: Vector3 = block_center + corner * (BLOCK * 0.5 - 1.2)
				poles.append([Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 1)), at + Vector3(0, 3.4, 0)), POLE_TONE.lerp(Color.WHITE, rng.randf_range(0.0, 0.22))])
				var to_center := -Vector3(at.x, 0, at.z).normalized()
				windows.append([Transform3D(Basis(Vector3.UP, atan2(to_center.x, to_center.z)).scaled(Vector3(0.7, 0.28, 1)), at + Vector3(0, 6.9, 0)), LAMP_TONE])
			# Carros lejanos aparcados en la calle del borde de la manzana.
			if rng.randf() < 0.75:
				var n := rng.randi_range(1, 3)
				for i in n:
					var along := rng.randf_range(-BLOCK * 0.38, BLOCK * 0.38)
					var horizontal := rng.randf() < 0.5
					var at := block_center + (Vector3(along, 0, BLOCK * 0.5 - 2.0) if horizontal else Vector3(BLOCK * 0.5 - 2.0, 0, along))
					var yaw := 0.0 if horizontal else PI * 0.5
					if rng.randf() < 0.5:
						yaw += PI
					var basis := Basis(Vector3.UP, yaw).scaled(Vector3(rng.randf_range(0.92, 1.12), 1.0, 1.0))
					cars.append([Transform3D(basis, at + Vector3(0, 0.62, 0)), CAR_TONES[rng.randi() % CAR_TONES.size()]])

	root.add_child(_make_multimesh(TYPE_BUILDINGS, _box_mesh(Vector3(1, 1, 1)), buildings, false))
	root.add_child(_make_multimesh(TYPE_WINDOWS, _quad_mesh(), windows, true))
	root.add_child(_make_multimesh(TYPE_POLES, _pole_mesh(), poles, false))
	root.add_child(_make_multimesh(TYPE_CARS, _box_mesh(Vector3(4.3, 1.25, 1.85)), cars, false))

	var summary := counts(root)
	root.set_meta("instance_counts", summary)
	return root


static func _add_building(rng: RandomNumberGenerator, lot: Vector3, buildings: Array, windows: Array) -> void:
	var w := rng.randf_range(7.5, 10.5)
	var d := rng.randf_range(7.5, 10.5)
	# Mas alto lejos del centro: skyline que crece hacia afuera.
	var dist := Vector2(lot.x, lot.z).length()
	var h := rng.randf_range(9.0, 16.0) + maxf(0.0, dist - INNER_RADIUS) * rng.randf_range(0.10, 0.30)
	var tone: Color = BUILDING_TONES[rng.randi() % BUILDING_TONES.size()]
	tone = tone.lerp(Color.WHITE, rng.randf_range(0.0, 0.10))
	buildings.append([Transform3D(Basis.IDENTITY.scaled(Vector3(w, h, d)), lot + Vector3(0, h * 0.5, 0)), tone])

	# Ventanas solo en las 2 caras que miran al centro jugable (las que se ven).
	var floors := int(h / 3.0)
	var cols_x := maxi(2, int(w / 2.6))
	var cols_z := maxi(2, int(d / 2.6))
	var face_x := -signf(lot.x) if absf(lot.x) > 1.0 else 1.0
	var face_z := -signf(lot.z) if absf(lot.z) > 1.0 else 1.0
	for floor_i in range(1, floors):
		var y := floor_i * 3.0
		for c in cols_x:
			if rng.randf() < 0.48:
				continue
			var x := lot.x - w * 0.5 + (c + 0.5) * (w / cols_x)
			var lit := rng.randf() < 0.42
			var col: Color = WINDOW_LIT[rng.randi() % WINDOW_LIT.size()] if lit else WINDOW_DARK
			var at := Vector3(x, y, lot.z + face_z * (d * 0.5 + 0.03))
			windows.append([Transform3D(Basis(Vector3.UP, 0.0 if face_z > 0 else PI).scaled(Vector3(1.05, 1.35, 1)), at), col])
		for c in cols_z:
			if rng.randf() < 0.48:
				continue
			var z := lot.z - d * 0.5 + (c + 0.5) * (d / cols_z)
			var lit := rng.randf() < 0.42
			var col: Color = WINDOW_LIT[rng.randi() % WINDOW_LIT.size()] if lit else WINDOW_DARK
			var at := Vector3(lot.x + face_x * (w * 0.5 + 0.03), y, z)
			windows.append([Transform3D(Basis(Vector3.UP, face_x * PI * 0.5).scaled(Vector3(1.05, 1.35, 1)), at), col])


static func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _quad_mesh() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)  # 2 triangulos por ventana, no caja de 12
	return mesh


static func _pole_mesh() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.09
	mesh.bottom_radius = 0.13
	mesh.height = 6.8
	mesh.radial_segments = 6
	mesh.rings = 1
	return mesh


static func _make_multimesh(type_name: String, mesh: Mesh, items: Array, unshaded: bool) -> MultiMeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true  # color por instancia manda
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.95
	if unshaded:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.metallic = 0.0
	if unshaded:
		# Ventanas/farolas encendidas sin ninguna luz nueva.
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])

	# Metas desde los datos fuente: el RS dummy headless no devuelve el
	# buffer (get_instance_* lee ceros), en device manda set_instance_*.
	var seen := {}
	var min_radius := INF
	for item in items:
		seen[(item[1] as Color).to_html()] = true
		var o: Vector3 = (item[0] as Transform3D).origin
		min_radius = minf(min_radius, Vector2(o.x, o.z).length())

	var node := MultiMeshInstance3D.new()
	node.set_meta("color_variety", seen.size())
	node.set_meta("min_radius", min_radius)
	node.name = "MM_" + type_name
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fondo gigante: sin esto el culling por AABB del mesh base lo apaga.
	node.custom_aabb = AABB(Vector3(-OUTER_RADIUS - 30, -5, -OUTER_RADIUS - 30),
		Vector3((OUTER_RADIUS + 30) * 2, 90, (OUTER_RADIUS + 30) * 2))
	return node


## Conteo real desde el arbol: instancias por tipo y draws (1 por tipo).
static func counts(root: Node) -> Dictionary:
	var out := {}
	var total := 0
	var draws := 0
	for type_name in TYPES:
		var node := root.get_node_or_null("MM_" + type_name) as MultiMeshInstance3D
		var n := 0
		if node != null and node.multimesh != null:
			n = node.multimesh.instance_count
			draws += node.multimesh.mesh.get_surface_count()  # 1 superficie = 1 draw
		out[type_name] = n
		total += n
	out["total_instances"] = total
	out["draw_calls"] = draws
	return out
