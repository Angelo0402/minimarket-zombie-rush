extends Node3D
## Distrito Minimarket v3 (Bob, Angelo aprobo 2026-12-24) PRUEBA.
## 100x100 m detailed district centered on the minimarket (origin).
## LOD: visibility_range by category + interior meshes (int_*) only
## visible when the player is inside/near the minimarket block.
## Collisions: AABBs derived from building geometry appended to the
## host map_boxes registry (same registry player/zombies/projectiles use).
## Gameplay spots (doors/boards/box/wall-buy/perks) are staged markers;
## existing campaign systems keep owning prices/sync (Dot lanes intact).

const MODEL := preload("res://art/props/distrito_minimarket_v3.glb")
const Colliders := preload("res://levels/distrito_v3_colliders.gd")
const Self := preload("res://levels/distrito_v3.gd")
const OFFSET := Vector3(0, 0, 55)

# Staged gameplay spots in district space (visual anchors already in GLB).
const SPOTS := {
	"mystery_box": Vector3(0, 0, -14),
	"perk_verde": Vector3(-16, 0, 0),
	"perk_roja": Vector3(16, 0, 0),
	"perk_azul": Vector3(0, 0, 16),
	"door_750": Vector3(-24, 0, -24),
	"door_1000": Vector3(24, 0, -24),
	"door_1250": Vector3(-24, 0, 24),
	"door_1500": Vector3(24, 0, 24),
}
# Boarded-window zombie spawn anchors (outside looking in).
const BOARD_SPAWNS: Array[Vector3] = [
	Vector3(-10, 0, -12), Vector3(10, 0, -12),
	Vector3(-12, 0, 10), Vector3(12, 0, 10),
	Vector3(0, 0, -18), Vector3(-18, 0, 0), Vector3(18, 0, 0),
]

var _interior: Array[MeshInstance3D] = []
var _host: Node
var _timer := 0.0
var interior_visible := true

static func spawn(parent: Node) -> Node3D:
	if parent.has_node("DistritoV3PRUEBA"):
		return parent.get_node("DistritoV3PRUEBA")
	var node: Node3D = Self.new()
	node.name = "DistritoV3PRUEBA"
	node._host = parent
	parent.add_child(node)
	node.position = OFFSET
	var model: Node3D = MODEL.instantiate()
	model.name = "DistritoModel"
	node.add_child(model)
	node._apply_lod(model)
	node._register_colliders(parent)
	node._stage_spots()
	var expand: Node3D = load("res://levels/distrito_expand.gd").spawn(parent)
	if parent.has_method("is_open_world_run") and parent.is_open_world_run() and not parent.has_node("DistritoSwarm"):
		var swarm: Node3D = load("res://levels/distrito_swarm.gd").new()
		parent.add_child(swarm)
		swarm.configure(parent)
		parent.set_meta("distrito_swarm", swarm)
	return node

func _apply_lod(model: Node) -> void:
	for child in model.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.name.begins_with("int__"):
				_interior.append(mi)
				mi.visibility_range_end = 34.0
				mi.visibility_range_end_margin = 4.0
			elif mi.name.contains("signo_") or mi.name.contains("neon_") or mi.name.contains("edificios_"):
				mi.visibility_range_end = 130.0
			elif mi.name.contains("asfalto") or mi.name.contains("aceras"):
				mi.visibility_range_end = 150.0
			else:
				mi.visibility_range_end = 60.0
				mi.visibility_range_end_margin = 6.0

func _register_colliders(parent: Node) -> void:
	if not ("map_boxes" in parent):
		return
	for b in Colliders.BOXES:
		var aabb := AABB(Vector3(b[0], 0.0, b[1]) + OFFSET, Vector3(b[2], 3.2, b[3]))
		if not parent.map_boxes.has(aabb):
			parent.map_boxes.append(aabb)

func _stage_spots() -> void:
	for key in SPOTS:
		var marker := Marker3D.new()
		marker.name = "Spot_" + key
		marker.position = SPOTS[key]
		add_child(marker)
	for i in BOARD_SPAWNS.size():
		var marker := Marker3D.new()
		marker.name = "BoardSpawn_%d" % i
		marker.position = BOARD_SPAWNS[i]
		add_child(marker)

func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	var near := true
	if _host and "player" in _host and _host.player:
		var p: Vector3 = _host.player.global_position
		near = absf(p.x) < 26.0 and p.z > OFFSET.z - 26.0 and p.z < OFFSET.z + 30.0
	if near != interior_visible:
		interior_visible = near
		for mi in _interior:
			mi.visible = near
