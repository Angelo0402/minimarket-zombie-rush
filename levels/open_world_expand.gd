extends Node3D
## Night open-world expansion. Adds west canal and east market districts around
## the existing street. MultiMesh batches, LOD ranges, and quality gating.
const MatShader := preload("res://levels/distrito_materials.gdshader")
const Distrito := preload("res://levels/distrito_v3.gd")
const STREETLIGHT := preload("res://art/props/streetlight.glb")
const SEDAN := preload("res://art/props/car_pack3_sedan.glb")
const HATCHBACK := preload("res://art/props/car_pack3_hatchback.glb")
const WAGON := preload("res://art/props/car_pack3_wagon.glb")
const PICKUP := preload("res://art/props/car_pack3_pickup.glb")
const CAR_SCENES := [SEDAN, HATCHBACK, WAGON, PICKUP]

const OLD_AREA_M2 := 6600.0
const WEST := Rect2(-55.0, 8.0, 31.8, 150.0)
const EAST := Rect2(14.9, 8.0, 31.1, 117.0)
const WEST_STREET_X := -40.5
const EAST_STREET_X := 30.5
const SPAWN_SITES: Array[Vector3] = [
	Vector3(-40.5, 0, 22.0), Vector3(-40.5, 0, 48.0), Vector3(-40.5, 0, 96.0),
	Vector3(30.5, 0, 24.0), Vector3(30.5, 0, 48.5), Vector3(30.5, 0, 88.0),
]

var solids: Array[AABB] = []
var _lamps: Array[OmniLight3D] = []
var _host: Node3D

static func build(host: Node3D) -> Node3D:
	if host.has_node("OpenWorldExpand"):
		return host.get_node("OpenWorldExpand")
	var node: Node3D = load("res://levels/open_world_expand.gd").new()
	node.name = "OpenWorldExpand"
	node._host = host
	host.add_child(node)
	node._build()
	return node

static func contains(p: Vector3) -> bool:
	var xz := Vector2(p.x, p.z)
	return WEST.has_point(xz) or EAST.has_point(xz)

static func new_area_m2() -> float:
	return WEST.size.x * WEST.size.y + EAST.size.x * EAST.size.y

func _profile() -> String:
	return Distrito.gfx_profile()

func _build() -> void:
	var profile := _profile()
	var dense := profile != "performance"
	_ground(WEST, Color("#3a3d42"))
	_ground(EAST, Color("#3c4046"))
	_street(WEST_STREET_X, WEST)
	_street(EAST_STREET_X, EAST)
	_sidewalks(WEST_STREET_X, WEST)
	_sidewalks(EAST_STREET_X, EAST)
	_blocks(WEST, true, dense)
	_blocks(EAST, false, dense)
	_facades(dense)
	_props(dense)
	_canal()
	_wet()
	_lights(profile)
	_thresholds()
	if "map_boxes" in _host:
		for box in solids:
			if not _host.map_boxes.has(box):
				_host.map_boxes.append(box)
	set_process(true)

func _ground(area: Rect2, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(area.size.x, 0.12, area.size.y)
	mesh.mesh = box
	mesh.position = Vector3(area.position.x + area.size.x * 0.5, -0.07, area.position.y + area.size.y * 0.5)
	mesh.material_override = _mat(color, 0.9)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = 150.0
	add_child(mesh)

func _street(x: float, area: Rect2) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(8.0, 0.04, area.size.y - 4.0)
	mesh.mesh = box
	mesh.position = Vector3(x, 0.01, area.position.y + area.size.y * 0.5)
	mesh.material_override = _mat(Color("#2a2e33"), 0.55)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = 130.0
	add_child(mesh)

func _sidewalks(street_x: float, area: Rect2) -> void:
	for side in [-1.0, 1.0]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.7, 0.08, area.size.y - 6.0)
		mesh.mesh = box
		mesh.position = Vector3(street_x + side * 4.85, 0.03, area.position.y + area.size.y * 0.5)
		mesh.material_override = _mat(Color("#6a675f"), 0.88)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visibility_range_end = 90.0
		add_child(mesh)

func _blocks(area: Rect2, west: bool, dense: bool) -> void:
	var batches := {"wall": [], "roof": [], "store": [], "glass": [], "trim": [], "awning": []}
	var z := area.position.y + 10.0
	var row := 0
	var step := 11.5 if dense else 16.0
	while z < area.position.y + area.size.y - 8.0:
		for side in [0, 1]:
			var x: float
			if west:
				x = -49.4 if side == 0 else -28.6
			else:
				x = 20.4 if side == 0 else 41.0
			# Leave the west service-lane mouth and east plaza mouth walkable.
			if west and side == 1 and absf(z - 24.0) < 8.0:
				continue
			if not west and side == 0 and absf(z - 49.2) < 8.0:
				continue
			var h := 5.2 + float((row + side * 2) % 5) * 1.15
			var depth := 6.4 if dense else 7.0
			var width := 5.6
			if west and side == 0:
				width = 4.6
			_push(batches.wall, Vector3(x, h * 0.5, z), Vector3(width, h, depth))
			_push(batches.roof, Vector3(x, h + 0.12, z), Vector3(width + 0.28, 0.22, depth + 0.28))
			var face := 1.0 if x < (WEST_STREET_X if west else EAST_STREET_X) else -1.0
			_push(batches.store, Vector3(x + face * (width * 0.5 + 0.04), 1.15, z), Vector3(0.1, 2.1, depth * 0.72))
			_push(batches.awning, Vector3(x + face * (width * 0.5 + 0.55), 2.35, z), Vector3(1.0, 0.08, depth * 0.7))
			if dense:
				for wz in [-1.6, 0.0, 1.6]:
					_push(batches.glass, Vector3(x + face * (width * 0.5 + 0.05), 3.5, z + wz), Vector3(0.08, 1.15, 0.85))
					if h > 6.4:
						_push(batches.glass, Vector3(x + face * (width * 0.5 + 0.05), 5.15, z + wz), Vector3(0.08, 1.05, 0.8))
			else:
				_push(batches.glass, Vector3(x + face * (width * 0.5 + 0.05), 3.6, z), Vector3(0.08, 1.2, 1.1))
			_push(batches.trim, Vector3(x, 2.55, z), Vector3(width * 0.82, 0.1, 0.1))
			solids.append(AABB(Vector3(x - width * 0.5, 0, z - depth * 0.5), Vector3(width, h, depth)))
		z += step
		row += 1
	_flush(batches.wall, Color("#5a463c"), 0.86, 80.0)
	_flush(batches.roof, Color("#2c3138"), 0.7, 100.0)
	_flush(batches.store, Color("#3d4a52"), 0.42, 55.0)
	_flush(batches.glass, Color("#8ec4d4"), 0.16, 58.0)
	_flush(batches.trim, Color("#c9b48a"), 0.45, 50.0)
	_flush(batches.awning, Color("#8a3030"), 0.62, 46.0)

func _facades(dense: bool) -> void:
	var signs := [
		["CANAL MARKET", Vector3(-36.2, 3.15, 24.0)],
		["WEST LAUNDRY", Vector3(-36.2, 3.15, 46.0)],
		["TIDE GOODS", Vector3(-45.0, 3.15, 62.0)],
		["EAST DEPOT", Vector3(26.4, 3.15, 24.0)],
		["NIGHT PHARMACY", Vector3(26.4, 3.15, 48.5)],
		["PLAZA MART", Vector3(34.8, 3.15, 72.0)],
	]
	if dense:
		signs.append(["CANAL CAFE", Vector3(-45.0, 3.15, 36.0)])
		signs.append(["EAST HARDWARE", Vector3(34.8, 3.15, 36.0)])
	for spec in signs:
		_sign(str(spec[0]), spec[1])

func _props(dense: bool) -> void:
	var debris: Array = []
	var trees: Array = []
	var posts: Array = []
	var car_spots := [
		Vector3(-43.6, 0, 20.0), Vector3(-37.4, 0, 34.0), Vector3(-43.6, 0, 58.0), Vector3(-37.4, 0, 82.0),
		Vector3(27.4, 0, 22.0), Vector3(33.6, 0, 40.0), Vector3(27.4, 0, 64.0), Vector3(33.6, 0, 90.0),
	]
	if dense:
		car_spots.append_array([
			Vector3(-43.6, 0, 108.0), Vector3(-37.4, 0, 128.0),
			Vector3(27.4, 0, 108.0), Vector3(33.6, 0, 52.0),
		])
	for i in car_spots.size():
		var p: Vector3 = car_spots[i]
		_car(p, i)
		solids.append(AABB(p + Vector3(-1.05, 0, -2.15), Vector3(2.1, 1.45, 4.3)))
	var tree_spots := [
		Vector3(-35.4, 0, 18.0), Vector3(-45.6, 0, 30.0), Vector3(-35.4, 0, 52.0), Vector3(-45.6, 0, 74.0),
		Vector3(-35.4, 0, 100.0), Vector3(-45.6, 0, 126.0),
		Vector3(25.6, 0, 18.0), Vector3(35.4, 0, 32.0), Vector3(25.6, 0, 56.0), Vector3(35.4, 0, 80.0),
		Vector3(25.6, 0, 104.0),
	]
	if not dense:
		tree_spots = tree_spots.slice(0, 6)
	for p in tree_spots:
		_push(trees, p + Vector3(0, 1.5, 0), Vector3(0.26, 3.0, 0.26))
		_push(trees, p + Vector3(0, 3.35, 0), Vector3(1.7, 1.5, 1.7))
		if dense:
			_push(trees, p + Vector3(0.35, 3.7, 0.2), Vector3(1.1, 1.0, 1.1))
	var debris_spots := [
		Vector3(-36.0, 0, 28.0), Vector3(-44.8, 0, 44.0), Vector3(-36.2, 0, 70.0), Vector3(-44.6, 0, 92.0),
		Vector3(26.2, 0, 30.0), Vector3(34.8, 0, 46.0), Vector3(26.4, 0, 70.0), Vector3(34.6, 0, 96.0),
	]
	if dense:
		debris_spots.append_array([
			Vector3(-36.1, 0, 116.0), Vector3(-44.7, 0, 140.0),
			Vector3(26.3, 0, 112.0), Vector3(34.7, 0, 60.0),
		])
	for p in debris_spots:
		_push(debris, p + Vector3(0, 0.18, 0), Vector3(0.72, 0.36, 0.52))
		_push(debris, p + Vector3(0.7, 0.12, 0.4), Vector3(0.4, 0.24, 0.38))
		_push(posts, p + Vector3(-0.9, 0.45, -0.6), Vector3(0.18, 0.9, 0.18))
	_flush(trees, Color("#2f5a38"), 0.8, 54.0)
	_flush(debris, Color("#4a433c"), 0.9, 38.0)
	_flush(posts, Color("#3a332c"), 0.7, 34.0)

func _car(at: Vector3, index: int) -> void:
	# Restore the pre-Grok good cars: same Pack3 spawn path as the alarm
	# cars (a5eeae5), with pack paint + optics, not a raw GLB instance.
	# load() not preload: blender_street_assets loads this file lazily.
	var assets = load("res://levels/blender_street_assets.gd")
	var pickup := index % CAR_SCENES.size() == 3
	var model: Node3D = assets.spawn_car(self, at, Color.WHITE, index % 2 == 0, pickup)
	model.name = "ExpandCar%d" % index
	_set_range(model, 62.0)

func _canal() -> void:
	var water := MeshInstance3D.new()
	water.name = "ExpandCanalWater"
	var box := BoxMesh.new()
	box.size = Vector3(2.8, 0.08, 56.0)
	water.mesh = box
	water.position = Vector3(-53.4, -0.04, 48.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#234e5e")
	mat.roughness = 0.18
	mat.metallic = 0.12
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visibility_range_end = 95.0
	add_child(water)
	var lip := MeshInstance3D.new()
	var lip_box := BoxMesh.new()
	lip_box.size = Vector3(0.28, 0.22, 56.0)
	lip.mesh = lip_box
	lip.position = Vector3(-51.85, 0.06, 48.0)
	lip.material_override = _mat(Color("#5c5850"), 0.8)
	lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lip.visibility_range_end = 80.0
	add_child(lip)

func _wet() -> void:
	for spec in [[WEST_STREET_X, "ExpandWetStreetWest", 48.0], [EAST_STREET_X, "ExpandWetStreetEast", 48.0]]:
		var wet := MeshInstance3D.new()
		wet.name = str(spec[1])
		var plane := PlaneMesh.new()
		plane.size = Vector2(7.6, 42.0)
		wet.mesh = plane
		wet.position = Vector3(float(spec[0]), 0.035, float(spec[2]))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#1c242c")
		mat.roughness = 0.22
		mat.metallic = 0.08
		wet.material_override = mat
		wet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wet.visibility_range_end = 72.0
		add_child(wet)

func _lights(profile: String) -> void:
	var count := 4 if profile == "performance" else (8 if profile == "balanced" else 12)
	var spots := [
		Vector3(-36.2, 0, 20.0), Vector3(-44.8, 0, 46.0), Vector3(-36.2, 0, 78.0), Vector3(-44.8, 0, 120.0),
		Vector3(26.2, 0, 22.0), Vector3(34.8, 0, 48.0), Vector3(26.2, 0, 76.0), Vector3(34.8, 0, 104.0),
		Vector3(-44.8, 0, 34.0), Vector3(34.8, 0, 34.0), Vector3(-36.2, 0, 140.0), Vector3(26.2, 0, 112.0),
	]
	for i in count:
		var lamp := OmniLight3D.new()
		lamp.name = "ExpandLamp%d" % i
		lamp.light_color = Color("#ffd2a1") if i % 2 == 0 else Color("#9fd4ff")
		lamp.light_energy = 1.7
		lamp.omni_range = 12.0
		lamp.shadow_enabled = false
		lamp.position = spots[i] + Vector3(0, 3.5, 0)
		add_child(lamp)
		_lamps.append(lamp)
		var pole: Node3D = STREETLIGHT.instantiate()
		pole.name = "ExpandStreetlight%d" % i
		pole.position = spots[i]
		pole.scale = Vector3.ONE * 0.62
		add_child(pole)
		_set_range(pole, 70.0)

func _thresholds() -> void:
	_sign("WEST CANAL", Vector3(-24.2, 3.0, 24.0))
	_sign("EAST MARKET", Vector3(16.4, 3.0, 49.2))

func _sign(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 42
	label.pixel_size = 0.012
	label.modulate = Color("#ffe7a8")
	label.outline_modulate = Color("#1a1208")
	label.outline_size = 8
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 46.0
	add_child(label)

func _mat(color: Color, rough: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MatShader
	var profile := _profile()
	var quality := 0.0 if profile == "performance" else (2.0 if profile == "quality" else 1.0)
	mat.set_shader_parameter("base_color", color)
	mat.set_shader_parameter("roughness_base", rough)
	mat.set_shader_parameter("quality", quality)
	mat.set_shader_parameter("normal_strength", 0.0 if quality <= 0.0 else 0.35)
	mat.set_shader_parameter("ao_strength", 0.18 if quality <= 0.0 else 0.35)
	return mat

func _push(batch: Array, at: Vector3, size: Vector3) -> void:
	batch.append(Transform3D(Basis.from_scale(size), at))

func _flush(batch: Array, color: Color, rough: float, lod: float) -> void:
	if batch.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.material = _mat(color, rough)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = batch.size()
	for i in batch.size():
		multi.set_instance_transform(i, batch[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = lod
	node.visibility_range_end_margin = 6.0
	add_child(node)

func _set_range(node: Node, distance: float) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).visibility_range_end = distance
	for child in node.get_children():
		_set_range(child, distance)

func free_at(p: Vector3) -> bool:
	if not contains(p):
		return false
	for box in solids:
		if p.x > box.position.x - 0.32 and p.x < box.end.x + 0.32 and p.z > box.position.z - 0.32 and p.z < box.end.z + 0.32:
			return false
	return true

func constrain(old: Vector3, target: Vector3) -> Vector3:
	var p := Vector3(old.x, target.y, old.z)
	var steps := maxi(1, ceili(Vector2(target.x - old.x, target.z - old.z).length() / 0.25))
	var delta := (target - old) / float(steps)
	for i in steps:
		var x := p + Vector3(delta.x, 0, 0)
		if _walkable(old, x):
			p = x
		var z := p + Vector3(0, 0, delta.z)
		if _walkable(old, z):
			p = z
	return p

func _walkable(old: Vector3, p: Vector3) -> bool:
	if contains(p):
		return free_at(p)
	return true

func spawn_site(player: Vector3, index: int) -> Vector3:
	if not contains(player):
		return Vector3.INF
	for j in SPAWN_SITES.size():
		var site: Vector3 = SPAWN_SITES[(index + j) % SPAWN_SITES.size()]
		if free_at(site) and site.distance_to(player) > 8.0 and site.distance_to(player) < 42.0:
			return site
	for j in SPAWN_SITES.size():
		var fallback: Vector3 = SPAWN_SITES[(index + j) % SPAWN_SITES.size()]
		if free_at(fallback):
			return fallback
	return Vector3.INF

func _process(_dt: float) -> void:
	if not is_instance_valid(_host) or not ("player" in _host) or _host.player == null:
		return
	var p: Vector3 = _host.player.global_position
	for lamp in _lamps:
		var fade := 1.0 - smoothstep(16.0, 28.0, p.distance_to(lamp.global_position))
		lamp.light_energy = 1.7 * fade
		lamp.visible = fade > 0.02
