extends RefCounted
## Bloque4 Arte PRUEBA: props reales CC0 (Poly Haven, ver assets/ASSET_LICENSES.md)
## interior + exterior del minimarket, noche. PBR 1k diffuse / 512 nor+arm.
## Solo bordes/esquinas: el carril de combate y la puerta quedan libres.
## Props grandes registran map_box (cover real); chicos solo visuales.

const PROPS := {
	"cardboard": ["res://assets/props/cardboard_box_01/cardboard_box_01.gltf", -0.1834, Vector3(0.39, 0.34, 0.52)],
	"plastic_crate": ["res://assets/props/plastic_crate_01/plastic_crate_01.gltf", 0.0, Vector3(0.30, 0.26, 0.41)],
	"wooden_crate": ["res://assets/props/wooden_crate_01/wooden_crate_01.gltf", -0.0079, Vector3(0.83, 0.35, 0.41)],
	"trash_can": ["res://assets/props/metal_trash_can/metal_trash_can.gltf", -0.0724, Vector3(0.61, 0.98, 0.56)],
	"barrel": ["res://assets/props/Barrel_01/Barrel_01.gltf", -0.0066, Vector3(0.56, 0.88, 0.56)],
	"trashbag": ["res://assets/props/trashbag/trashbag.gltf", -0.0015, Vector3(0.53, 0.57, 0.46)],
	"extinguisher": ["res://assets/props/korean_fire_extinguisher_01/korean_fire_extinguisher_01.gltf", 0.0, Vector3(0.28, 0.66, 0.37)],
}
# [kind, pos(x, base_y, z), yaw, scale, cover]
const PLACEMENTS := [
	# Interior (z<9): esquinas y contra pared, fuera del carril central.
	["cardboard", Vector3(-3.55, 0, -6.85), 0.4, 1.6, true],
	["cardboard", Vector3(-3.49, 0.55, -6.79), -0.3, 1.3, false],
	["plastic_crate", Vector3(0.85, 0, -6.15), 0.0, 1.5, true],
	["plastic_crate", Vector3(0.85, 0.40, -6.15), 0.35, 1.5, false],
	["wooden_crate", Vector3(-4.05, 0, 6.15), 1.57, 1.4, true],
	["trash_can", Vector3(-6.35, 0, 7.85), 0.0, 1.15, true],
	["trashbag", Vector3(-6.30, 0, 8.45), 1.1, 1.2, false],
	["extinguisher", Vector3(1.85, 0, 8.55), 3.14, 1.1, false],
	# Exterior noche (z>9): acera frente a la tienda, bajo farolas existentes.
	["barrel", Vector3(-4.70, 0, 10.70), 0.0, 1.25, true],
	["barrel", Vector3(-5.45, 0, 10.55), 1.2, 1.25, true],
	["trashbag", Vector3(-3.95, 0, 10.55), 0.6, 1.25, false],
	["trash_can", Vector3(4.75, 0, 10.60), 0.7, 1.15, true],
	["trashbag", Vector3(5.55, 0, 10.40), 2.1, 1.2, false],
	["cardboard", Vector3(6.20, 0, 11.35), -0.5, 1.6, true],
	["wooden_crate", Vector3(-6.55, 0, 13.60), 0.2, 1.5, true],
	["plastic_crate", Vector3(-6.55, 0.53, 13.60), -0.25, 1.5, false],
	["extinguisher", Vector3(-1.85, 0, 9.58), 0.0, 1.1, false],
]

static func apply(game: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Cc0Props"
	game.add_child(root)
	var cache := {}
	for p in PLACEMENTS:
		var kind: String = p[0]
		if not cache.has(kind):
			cache[kind] = load(PROPS[kind][0]) as PackedScene
		var scene: PackedScene = cache[kind]
		if scene == null:
			continue
		var node := scene.instantiate() as Node3D
		var pos: Vector3 = p[1]
		var s: float = p[3]
		node.name = "Prop_" + kind
		node.scale = Vector3.ONE * s
		node.rotation.y = p[2]
		# min_y medido del AABB: apoya exacto sobre piso/base, sin flotar ni hundirse.
		node.position = Vector3(pos.x, pos.y - float(PROPS[kind][1]) * s, pos.z)
		node.set_meta("cc0_kind", kind)
		node.set_meta("exterior", pos.z > 9.03)
		root.add_child(node)
		if p[4]:
			var size: Vector3 = PROPS[kind][2] * s
			if absf(sin(p[2])) > 0.7:
				size = Vector3(size.z, size.y, size.x)
			game.map_boxes.append(AABB(Vector3(pos.x, pos.y, pos.z) - Vector3(size.x, 0, size.z) * 0.5, size))
	return root
