extends RefCounted
## Giant connected city ring around the minimarket (PRUEBA, asiento 1/6
## DISTRITOS, carril ambiente). Layout data + cheap builder only: no
## gameplay, no collision, no lights, no labels, no character work.
##
## How it stays 60fps-cheap on Galaxy:
## - Every box is a MultiMesh instance (12 tris). Two batches per district
##   (lit solids + unshaded glow) = 18 draw calls for the whole city.
## - Per-district nodes carry a custom AABB, so frustum culling drops whole
##   districts behind the camera. Detail is tiered by distance from the
##   playable core: near manzanas get windows/storefronts, far ones are
##   plain masses, and the skyline ring is silhouettes only. Nothing here
##   loads detail for districts the player cannot see yet.
## - update_streaming() can toggle whole districts by distance later
##   (streaming seat); it is not hooked into the frame loop here.
##
## Geography: playable core (market + street + Mercer block) is roughly
## x[-15,15] z[-9,63]. CORE keeps a clear margin around it; avenues at
## x=0 and z=55 continue the plaza axes, side avenues run along the walls.

const CORE := Rect2(-19.0, -15.0, 38.0, 84.0) # x[-19,19] z[-15,69]
const CITY_CENTER := Vector2(0.0, 27.0)
const PITCH := 28.0 # manzana 20m + street 8m
const BLOCK := 20.0
const STREET_X: Array[float] = [-112.0, -84.0, -56.0, -28.0, 0.0, 28.0, 56.0, 84.0, 112.0]
const STREET_Z: Array[float] = [-85.0, -57.0, -29.0, -1.0, 27.0, 55.0, 83.0, 111.0, 139.0]
const AVENUES := {"vertical_x": [0.0, -28.0, 28.0], "horizontal_z": [55.0, 83.0, -29.0]}

# District layout data. Rects tile the ring around CORE with no overlap.
# heights = [min, max] building height before the distance-tier factor.
const DISTRICTS: Array[Dictionary] = [
	{"id": "northwest", "rect": Rect2(-140, -113, 98, 98), "heights": [14.0, 34.0],
		"body": ["#3d4356", "#4a4050", "#37424e"], "roof": "#232833", "glow": "#ffc98a", "ground": "#252b36"},
	{"id": "north", "rect": Rect2(-42, -113, 84, 98), "heights": [16.0, 38.0],
		"body": ["#424a63", "#3a4152", "#4d4453"], "roof": "#262b38", "glow": "#a8d8ff", "ground": "#272d3a"},
	{"id": "northeast", "rect": Rect2(42, -113, 98, 98), "heights": [14.0, 36.0],
		"body": ["#3c4a52", "#454052", "#39424f"], "roof": "#232a30", "glow": "#9fe8d8", "ground": "#252c33"},
	{"id": "west", "rect": Rect2(-140, -15, 121, 84), "heights": [11.0, 28.0],
		"body": ["#4d4038", "#424a58", "#3d3a4d"], "roof": "#2a2521", "glow": "#ffb37a", "ground": "#2b2729"},
	{"id": "east", "rect": Rect2(19, -15, 121, 84), "heights": [11.0, 30.0],
		"body": ["#3a4d4a", "#454257", "#4a3f3a"], "roof": "#242e2c", "glow": "#ffe29a", "ground": "#272d2b"},
	{"id": "southwest", "rect": Rect2(-140, 69, 98, 98), "heights": [13.0, 32.0],
		"body": ["#4a3d47", "#3e4657", "#443c36"], "roof": "#2b2329", "glow": "#ff9e8a", "ground": "#2a252b"},
	{"id": "south", "rect": Rect2(-42, 69, 84, 98), "heights": [15.0, 36.0],
		"body": ["#414863", "#4d4250", "#39434f"], "roof": "#272c3a", "glow": "#ffd28a", "ground": "#282d38"},
	{"id": "southeast", "rect": Rect2(42, 69, 98, 98), "heights": [13.0, 34.0],
		"body": ["#3d4a45", "#474055", "#4a4038"], "roof": "#252d2a", "glow": "#a8ffc9", "ground": "#262c2a"},
]
const SKYLINE_ID := "skyline"
const SKYLINE_TOWERS := 52

static func _rand(seed_value: int) -> float:
	# Deterministic hash noise: same city every build, no RNG state.
	return fposmod(sin(float(seed_value) * 12.9898) * 43758.5453, 1.0)

static func _pick(seed_value: int, options: Array) -> Variant:
	return options[int(_rand(seed_value) * float(options.size())) % options.size()]

static func district_for(center: Vector2) -> Dictionary:
	if center.y < CORE.position.y:
		return DISTRICTS[0] if center.x < -42.0 else (DISTRICTS[2] if center.x > 42.0 else DISTRICTS[1])
	if center.y > CORE.position.y + CORE.size.y:
		return DISTRICTS[5] if center.x < -42.0 else (DISTRICTS[7] if center.x > 42.0 else DISTRICTS[6])
	return DISTRICTS[3] if center.x < 0.0 else DISTRICTS[4]

static func _core_distance(p: Vector2) -> float:
	var nearest := Vector2(
		clampf(p.x, CORE.position.x, CORE.position.x + CORE.size.x),
		clampf(p.y, CORE.position.y, CORE.position.y + CORE.size.y))
	return p.distance_to(nearest)

static func _put(batch: Array, color: Color, pos: Vector3, size: Vector3, rot_y := 0.0) -> void:
	var basis := Basis(Vector3.UP, rot_y).scaled(size) if rot_y != 0.0 else Basis.from_scale(size)
	batch.append([Transform3D(basis, pos), color])

static func _batch(root: Node3D, batch: Array, node_name: String, lit: bool, bounds: AABB) -> void:
	if batch.is_empty():
		return
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = BoxMesh.new() # unit box, 12 tris; scale carries the size
	mesh.instance_count = batch.size()
	for i in range(batch.size()):
		mesh.set_instance_transform(i, batch[i][0])
		mesh.set_instance_color(i, batch[i][1])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if not lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = bounds # whole-district frustum culling
	root.add_child(node)

static func _district_bounds(rect: Rect2, height: float) -> AABB:
	return AABB(Vector3(rect.position.x, -1.0, rect.position.y),
		Vector3(rect.size.x, height + 1.0, rect.size.y))

static func _windows(glow: Array, seed_value: int, center: Vector2, size: Vector2,
		height: float, color: Color) -> void:
	# Lit windows only on the facade facing the playable core.
	var face := Vector2.ZERO
	if center.x > CORE.position.x + CORE.size.x:
		face = Vector2(-1, 0)
	elif center.x < CORE.position.x:
		face = Vector2(1, 0)
	elif center.y > CORE.position.y + CORE.size.y:
		face = Vector2(0, -1)
	else:
		face = Vector2(0, 1)
	var facade_width := size.y if face.x != 0.0 else size.x
	var cols := clampi(int(facade_width / 2.6), 2, 4)
	var rows := clampi(int(height / 3.2), 2, 6)
	for c in range(cols):
		for r in range(rows):
			if _rand(seed_value + c * 31 + r * 57) < 0.38:
				continue # dark window: no instance at all
			var along := (float(c) + 0.5) / float(cols) - 0.5
			var offset := Vector2(face.x * (size.x * 0.5 + 0.04), face.y * (size.y * 0.5 + 0.04))
			if face.x != 0.0:
				offset.y = along * (size.y - 1.6)
			else:
				offset.x = along * (size.x - 1.6)
			var warm := color.lerp(Color("#fff3d6"), _rand(seed_value + c + r * 7) * 0.55)
			_put(glow, warm, Vector3(center.x + offset.x, 2.6 + float(r) * 3.0, center.y + offset.y),
				Vector3(0.07, 1.15, 0.85) if face.x != 0.0 else Vector3(0.85, 1.15, 0.07))

static func _building(solid: Array, glow: Array, district: Dictionary, seed_value: int,
		center: Vector2, lot: Vector2, tier: int) -> void:
	var heights: Array = district["heights"]
	var tier_factor: float = [0.55, 0.85, 1.2][tier]
	var height: float = lerpf(float(heights[0]), float(heights[1]), _rand(seed_value + 3)) * tier_factor
	var size := Vector2(lot.x * lerpf(0.78, 0.94, _rand(seed_value + 5)),
		lot.y * lerpf(0.78, 0.94, _rand(seed_value + 7)))
	var body := Color(String(_pick(seed_value + 11, district["body"])))
	body = body.lerp(Color("#101623"), float(tier) * 0.16) # aerial perspective
	_put(solid, body, Vector3(center.x, height * 0.5, center.y), Vector3(size.x, height, size.y))
	_put(solid, Color(String(district["roof"])), Vector3(center.x, height + 0.22, center.y),
		Vector3(size.x + 0.35, 0.45, size.y + 0.35))
	if tier == 0:
		_windows(glow, seed_value, center, size, height, Color(String(district["glow"])))
		if _rand(seed_value + 13) < 0.55: # storefront glow facing the street
			var to_core := (CITY_CENTER - center).normalized()
			var edge := Vector2(signf(to_core.x) * size.x * 0.5, signf(to_core.y) * size.y * 0.5)
			if absf(to_core.x) > absf(to_core.y):
				_put(glow, Color(String(district["glow"])).lerp(Color.WHITE, 0.25),
					Vector3(center.x + edge.x + signf(to_core.x) * 0.05, 1.15, center.y),
					Vector3(0.08, 1.7, size.y * 0.72))
			else:
				_put(glow, Color(String(district["glow"])).lerp(Color.WHITE, 0.25),
					Vector3(center.x, 1.15, center.y + edge.y + signf(to_core.y) * 0.05),
					Vector3(size.x * 0.72, 1.7, 0.08))
	elif tier == 1:
		# One lit band reads as occupied floors from the core; no window grid.
		_put(glow, Color(String(district["glow"])).lerp(Color("#101623"), 0.45),
			Vector3(center.x, height * 0.62, center.y), Vector3(size.x + 0.06, 0.55, size.y + 0.06))
	if _rand(seed_value + 17) < 0.5: # rooftop AC box
		_put(solid, Color("#39404c"), Vector3(center.x + size.x * 0.22, height + 0.85,
			center.y - size.y * 0.18), Vector3(1.7, 0.85, 1.3))
	if tier > 0 and _rand(seed_value + 19) < 0.3: # antenna + beacon
		_put(solid, Color("#1c222e"), Vector3(center.x, height + 2.2, center.y), Vector3(0.16, 4.0, 0.16))
		_put(glow, Color("#ff4a4a"), Vector3(center.x, height + 4.3, center.y), Vector3(0.32, 0.32, 0.32))

static func _manzana(solid: Array, glow: Array, center: Vector2) -> void:
	var district := district_for(center)
	var dist := _core_distance(center)
	var tier := 0 if dist < 48.0 else (1 if dist < 95.0 else 2)
	var block_rect := Rect2(center - Vector2(BLOCK, BLOCK) * 0.5, Vector2(BLOCK, BLOCK))
	if not block_rect.intersects(CORE.grow(0.5)):
		_put(solid, Color("#3a4049"), Vector3(center.x, -0.06, center.y),
			Vector3(BLOCK + 0.8, 0.12, BLOCK + 0.8)) # sidewalk slab
	var seed_base := int(center.x + 200.0) * 131 + int(center.y + 200.0) * 17
	if tier == 2:
		var lot := Vector2(BLOCK * 0.92, BLOCK * 0.92)
		if not Rect2(center - lot * 0.5, lot).intersects(CORE.grow(0.5)):
			_building(solid, glow, district, seed_base, center, lot, tier)
		return
	var lots_per_side := 2
	var lot_size := BLOCK / float(lots_per_side)
	for ix in range(lots_per_side):
		for iz in range(lots_per_side):
			if tier == 1 and ix == 1:
				continue # mid tier: two masses per manzana, not four
			var lot_center := center + Vector2((float(ix) - 0.5) * lot_size,
				(float(iz) - 0.5) * lot_size)
			var lot := Vector2(lot_size, lot_size * (2.0 if tier == 1 else 1.0))
			if Rect2(lot_center - lot * 0.5, lot).intersects(CORE.grow(0.5)):
				continue # avenue along the market walls stays open
			_building(solid, glow, district, seed_base + ix * 101 + iz * 37, lot_center, lot, tier)
	if tier == 0 and _rand(seed_base + 23) < 0.6: # street tree on a corner
		var corner := center + Vector2(BLOCK * 0.44, BLOCK * 0.44)
		if not CORE.grow(2.0).has_point(corner):
			_put(solid, Color("#2e2620"), Vector3(corner.x, 0.9, corner.y), Vector3(0.28, 1.8, 0.28))
			_put(solid, Color("#2c4531"), Vector3(corner.x, 2.9, corner.y), Vector3(1.9, 2.4, 1.9))

static func _streets(solid: Array, glow: Array, district: Dictionary) -> void:
	var rect: Rect2 = district["rect"]
	_put(solid, Color(String(district["ground"])),
		Vector3(rect.get_center().x, -0.24, rect.get_center().y),
		Vector3(rect.size.x, 0.12, rect.size.y)) # asphalt under the whole district
	var lane := Color("#8a7a4a").lerp(Color("#101623"), 0.35)
	for x in STREET_X:
		if x > rect.position.x and x < rect.position.x + rect.size.x:
			_put(solid, lane, Vector3(x, -0.16, rect.get_center().y), Vector3(0.22, 0.03, rect.size.y))
	for z in STREET_Z:
		if z > rect.position.y and z < rect.position.y + rect.size.y:
			_put(solid, lane, Vector3(rect.get_center().x, -0.16, z), Vector3(rect.size.x, 0.03, 0.22))
	# Streetlights (emissive heads only, zero OmniLights) at near intersections.
	for x in STREET_X:
		for z in STREET_Z:
			var p := Vector2(x + 4.6, z + 4.6)
			if not rect.has_point(p) or _core_distance(p) > 62.0 or CORE.grow(3.0).has_point(p):
				continue
			_put(solid, Color("#20262f"), Vector3(p.x, 2.3, p.y), Vector3(0.18, 4.6, 0.18))
			_put(glow, Color(String(district["glow"])), Vector3(p.x, 4.7, p.y), Vector3(0.55, 0.22, 0.55))

static func _landmarks(solid: Array, glow: Array, district_id: String) -> void:
	if district_id == "southeast": # construction crane silhouette
		var base := Vector3(98, 0, 125)
		_put(solid, Color("#2c2f38"), base + Vector3(0, 23, 0), Vector3(1.1, 46, 1.1))
		_put(solid, Color("#2c2f38"), base + Vector3(-9, 45.4, 0), Vector3(30, 0.8, 0.8))
		_put(solid, Color("#2c2f38"), base + Vector3(6.5, 45.4, 0), Vector3(7, 1.6, 1.6))
		_put(solid, Color("#23262e"), base + Vector3(-20, 36, 0), Vector3(0.14, 18, 0.14))
		_put(glow, Color("#ff4a4a"), base + Vector3(0, 46.6, 0), Vector3(0.4, 0.4, 0.4))
	elif district_id == "northwest": # water tower
		var base := Vector3(-98, 0, -71)
		for sx in [-2.6, 2.6]:
			for sz in [-2.6, 2.6]:
				_put(solid, Color("#262b33"), base + Vector3(sx, 8, sz), Vector3(0.5, 16, 0.5))
		_put(solid, Color("#39424e"), base + Vector3(0, 19.5, 0), Vector3(8.4, 7.0, 8.4))
		_put(solid, Color("#232a33"), base + Vector3(0, 23.8, 0), Vector3(6.2, 1.8, 6.2))
		_put(glow, Color("#ff4a4a"), base + Vector3(0, 25.1, 0), Vector3(0.35, 0.35, 0.35))

static func _parked_cars(solid: Array, glow: Array) -> void:
	# Static silhouettes along the avenues nearest the core. No actors.
	var spots: Array = []
	for i in range(6):
		spots.append([Vector2(-24.8, -20.0 + float(i) * 17.0), 0.0])
		spots.append([Vector2(24.8, -12.0 + float(i) * 17.0), 0.0])
		spots.append([Vector2(-38.0 + float(i) * 15.0, 79.8), PI / 2.0])
	for i in range(spots.size()):
		var p: Vector2 = spots[i][0]
		if CORE.grow(2.0).has_point(p):
			continue
		var rot: float = spots[i][1]
		var paint := Color(String(_pick(i * 41 + 7, ["#4a5468", "#5d4a4a", "#46584f", "#585064", "#6b6250"])))
		_put(solid, paint, Vector3(p.x, 0.55, p.y), Vector3(1.8, 0.75, 4.3), rot)
		_put(solid, Color("#1e2836"), Vector3(p.x, 1.12, p.y), Vector3(1.6, 0.55, 2.2), rot)
		_put(glow, Color("#ffe9b0"), Vector3(p.x, 0.62, p.y) +
			Vector3(sin(rot), 0, cos(rot)) * 2.16, Vector3(1.3, 0.22, 0.08), rot)

static func _skyline(root: Node3D) -> void:
	var solid: Array = []
	var glow: Array = []
	for i in range(SKYLINE_TOWERS):
		var angle := TAU * float(i) / float(SKYLINE_TOWERS) + _rand(i * 13 + 1) * 0.05
		var radius := 190.0 + _rand(i * 13 + 2) * 80.0
		var p := CITY_CENTER + Vector2(cos(angle), sin(angle)) * radius
		if Rect2(-152, -125, 304, 304).has_point(p):
			p = CITY_CENTER + Vector2(cos(angle), sin(angle)) * (radius + 75.0)
		var height := 38.0 + _rand(i * 13 + 3) * 54.0
		var width := 16.0 + _rand(i * 13 + 4) * 15.0
		var tone := Color("#151d2e").lerp(Color("#232f47"), _rand(i * 13 + 5))
		_put(solid, tone, Vector3(p.x, height * 0.5, p.y), Vector3(width, height, width), angle)
		_put(solid, tone.darkened(0.25), Vector3(p.x, height + 1.2, p.y),
			Vector3(width * 0.55, 2.4, width * 0.55), angle)
		if _rand(i * 13 + 6) < 0.7: # one lit vertical strip per tower
			_put(glow, Color("#c9a86a").lerp(Color("#101623"), 0.55),
				Vector3(p.x, height * 0.52, p.y), Vector3(width + 0.15, height * 0.72, 0.3), angle)
		if _rand(i * 13 + 7) < 0.45:
			_put(glow, Color("#ff4a4a"), Vector3(p.x, height + 3.0, p.y), Vector3(0.5, 0.5, 0.5))
	var node := Node3D.new()
	node.name = "CityDistrict_" + SKYLINE_ID
	node.set_meta(&"district_id", SKYLINE_ID)
	node.set_meta(&"center", CITY_CENTER)
	node.set_meta(&"radius", 400.0)
	root.add_child(node)
	var bounds := AABB(Vector3(-360, -1, -330), Vector3(720, 110, 720))
	_batch(node, solid, "Solid", true, bounds)
	_batch(node, glow, "Glow", false, bounds)

static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "CityDistricts"
	parent.add_child(root)
	# Generate every manzana once, bucketed into its district's batches.
	var buckets := {}
	for district in DISTRICTS:
		buckets[district["id"]] = {"solid": [], "glow": [], "district": district}
	for kx in range(-5, 5):
		for kz in range(-4, 6):
			var center := Vector2(14.0 + PITCH * float(kx), 13.0 + PITCH * float(kz))
			var bucket: Dictionary = buckets[district_for(center)["id"]]
			_manzana(bucket["solid"], bucket["glow"], center)
	_parked_cars(buckets["east"]["solid"], buckets["east"]["glow"])
	for district in DISTRICTS:
		var bucket: Dictionary = buckets[district["id"]]
		_streets(bucket["solid"], bucket["glow"], district)
		_landmarks(bucket["solid"], bucket["glow"], String(district["id"]))
		var node := Node3D.new()
		node.name = "CityDistrict_" + String(district["id"])
		node.set_meta(&"district_id", district["id"])
		var rect: Rect2 = district["rect"]
		node.set_meta(&"center", rect.get_center())
		node.set_meta(&"radius", rect.size.length() * 0.5)
		root.add_child(node)
		var bounds := _district_bounds(rect, 60.0)
		_batch(node, bucket["solid"], "Solid", true, bounds)
		_batch(node, bucket["glow"], "Glow", false, bounds)
	_skyline(root)
	return root

static func update_streaming(root: Node3D, player_pos: Vector3, show_radius := 190.0) -> int:
	# Toggle whole districts by distance; skyline always stays. Returns the
	# number of visible districts. Not hooked per-frame in this tranche.
	var visible_count := 0
	for node in root.get_children():
		if not node.has_meta(&"district_id"):
			continue
		if String(node.get_meta(&"district_id")) == SKYLINE_ID:
			node.visible = true
			visible_count += 1
			continue
		var center: Vector2 = node.get_meta(&"center")
		var reach := show_radius + float(node.get_meta(&"radius"))
		node.visible = Vector2(player_pos.x, player_pos.z).distance_to(center) <= reach
		if node.visible:
			visible_count += 1
	return visible_count

static func census(root: Node) -> Dictionary:
	var out := {"nodes": 0, "batches": 0, "instances": 0, "tris": 0,
		"lights": 0, "labels": 0, "districts": 0}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		out["nodes"] += 1
		if node.has_meta(&"district_id"):
			out["districts"] += 1
		if node is MultiMeshInstance3D:
			var count := (node as MultiMeshInstance3D).multimesh.instance_count
			out["batches"] += 1
			out["instances"] += count
			out["tris"] += count * 12 # unit BoxMesh
		elif node is Light3D:
			out["lights"] += 1
		elif node is Label3D:
			out["labels"] += 1
		for child in node.get_children():
			stack.append(child)
	return out
