extends Node3D
## Multi-block ring around Distrito v3. Reuses that district as the core.
## LOD0-3 + impostor + HLOD, chunk streaming, occlusion. PRUEBA.

const STYLES: Array[String] = ["ladrillo", "concreto", "teal", "arena"]
const CHUNK := 40.0
var _chunks: Array[Dictionary] = []
var _host: Node

static func spawn(parent: Node) -> Node3D:
	if parent.has_node("DistritoExpandPRUEBA"):
		return parent.get_node("DistritoExpandPRUEBA")
	var node: Node3D = load("res://levels/distrito_expand.gd").new()
	node.name = "DistritoExpandPRUEBA"
	node._host = parent
	parent.add_child(node)
	node._build()
	return node

static func covers(old: Vector3, target: Vector3) -> bool:
	return _outside_corridor(old) or _outside_corridor(target)

static func _outside_corridor(p: Vector3) -> bool:
	if p.z < 8.0 or p.z > 108.0:
		return false
	if absf(p.x) > 88.0:
		return false
	var limit := 14.9
	if p.z > 62.55:
		limit = 15.65
	elif p.z > 31.7:
		limit = 14.9
	else:
		limit = 23.2
	return absf(p.x) > limit - 0.05 or p.x < -limit

static func constrain(game: Node, old: Vector3, target: Vector3) -> Vector3:
	var out := target
	out.x = clampf(out.x, -86.0, 86.0)
	out.z = clampf(out.z, 8.5, 106.5)
	out.y = 0.0
	if "map_boxes" in game:
		for body in game.map_boxes:
			var block: AABB = body.grow(0.27)
			var probe := out + Vector3.UP * 0.73
			if not block.has_point(probe):
				continue
			if block.has_point(old + Vector3.UP * 0.73):
				continue
			if not block.has_point(Vector3(old.x, 0.73, out.z)):
				out.x = old.x
			elif not block.has_point(Vector3(out.x, 0.73, old.z)):
				out.z = old.z
			else:
				out = old
	return out

func _build() -> void:
	_ground()
	var spots: Array[Vector3] = []
	for ix in range(-2, 3):
		for iz in range(0, 3):
			var cx := float(ix) * CHUNK
			var cz := 28.0 + float(iz) * CHUNK
			if absf(cx) < 18.0 and cz > 20.0 and cz < 90.0:
				continue
			_chunks.append(_chunk(cx, cz, ix, iz))
			spots.append(Vector3(cx, 0, cz + 14.0))
	set_meta("street_spots", spots)
	var vp := get_viewport()
	if vp:
		vp.use_occlusion_culling = true

func _ground() -> void:
	var slab := _box(Vector3(176, 0.08, 104), Color("#2a3340"))
	slab.position = Vector3(0, -0.05, 58)
	slab.visibility_range_end = 180.0
	add_child(slab)

func _chunk(cx: float, cz: float, ix: int, iz: int) -> Dictionary:
	var chunk := Node3D.new()
	chunk.name = "Expand_%d_%d" % [ix, iz]
	chunk.position = Vector3(cx, 0, cz)
	add_child(chunk)
	var detail := Node3D.new()
	detail.name = "Detail"
	chunk.add_child(detail)
	var hlod := Node3D.new()
	hlod.name = "HLOD"
	chunk.add_child(hlod)
	var style: String = STYLES[posmod(ix * 3 + iz, STYLES.size())]
	_building(detail, style, Vector3(-8, 0, -6), 0.0)
	_building(detail, STYLES[posmod(ix + iz + 1, STYLES.size())], Vector3(8, 0, 7), PI)
	_street(detail, cx, cz)
	var mass := _box(Vector3(28, 12, 28), Color("#2b3540"))
	mass.position = Vector3(0, 6, 0)
	hlod.add_child(mass)
	_range(mass, 100.0, 420.0, 20.0)
	var occ := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	box.size = Vector3(30, 14, 30)
	occ.occluder = box
	occ.position = Vector3(0, 7, 0)
	chunk.add_child(occ)
	return {"cx": cx, "cz": cz, "detail": detail, "hlod": hlod}

func _building(parent: Node3D, style: String, local: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.position = local
	holder.rotation.y = yaw
	parent.add_child(holder)
	var paths := [
		"res://art/props/distrito_expand/%s_lod0.glb" % style,
		"res://art/props/distrito_expand/%s_lod1.glb" % style,
		"res://art/props/distrito_expand/%s_lod2.glb" % style,
	]
	var ranges := [[0.0, 24.0, 5.0], [20.0, 52.0, 6.0], [46.0, 100.0, 8.0]]
	for i in range(3):
		var inst := _instance(paths[i], Vector3(12, 12.8, 10))
		holder.add_child(inst)
		_range(inst, ranges[i][0], ranges[i][1], ranges[i][2])
	var impostor := _box(Vector3(12, 12.8, 10), Color("#3c4650"))
	impostor.position = Vector3(0, 6.4, 0)
	holder.add_child(impostor)
	_range(impostor, 90.0, 180.0, 12.0)
	if _host and "map_boxes" in _host:
		var origin: Vector3 = parent.get_parent().position + local
		var aabb := AABB(origin + Vector3(-6, 0, -5), Vector3(12, 12.8, 10))
		if not _host.map_boxes.has(aabb):
			_host.map_boxes.append(aabb)

func _street(parent: Node3D, cx: float, cz: float) -> void:
	var lamp := _box(Vector3(0.16, 4.4, 0.16), Color("#303a42"))
	lamp.position = Vector3(0, 2.2, 16)
	parent.add_child(lamp)
	_range(lamp, 0.0, 70.0, 6.0)
	var head := _box(Vector3(0.4, 0.16, 0.5), Color("#ffc874"))
	head.position = Vector3(0, 4.4, 15.6)
	parent.add_child(head)
	_range(head, 0.0, 90.0, 8.0)

func _instance(path: String, fallback: Vector3) -> Node3D:
	if ResourceLoader.exists(path):
		var packed: Resource = load(path)
		if packed is PackedScene:
			return (packed as PackedScene).instantiate()
	var mesh := _box(fallback, Color("#3c4650"))
	mesh.position.y = fallback.y * 0.5
	return mesh

func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _range(node: Node, begin: float, end: float, margin: float) -> void:
	if node is GeometryInstance3D:
		var geo := node as GeometryInstance3D
		geo.visibility_range_begin = begin
		geo.visibility_range_end = end
		geo.visibility_range_begin_margin = margin
		geo.visibility_range_end_margin = margin
		geo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for child in node.get_children():
		_range(child, begin, end, margin)

func _process(_dt: float) -> void:
	if _host == null or not ("player" in _host) or _host.player == null:
		return
	var p: Vector3 = _host.player.global_position
	var view := get_viewport()
	if view and view.get_camera_3d():
		p = view.get_camera_3d().global_position
	for chunk in _chunks:
		var dx: float = p.x - float(chunk.cx)
		var dz: float = p.z - float(chunk.cz)
		var dist := sqrt(dx * dx + dz * dz)
		chunk.detail.visible = dist < 118.0
		chunk.hlod.visible = dist >= 90.0 and dist < 430.0
