extends Node3D
## Original detailed facades (Muse lane, MASTER PROMPT 2026-12-23).
## Dresses the grey side buildings (laundromat / parking walls at x=+-11.32,
## front face z=8.86) with framed windows, entries, shopfronts, sign bands
## and varied materials. Pure overlay: no collision, no lights, 2 draws
## (solid + glass SurfaceTool batches), nothing proud of z=9.0 so the
## walkway (z>=9.07) and street routes stay clear. Buildings stay solid:
## the existing wall boxes keep blocking, these are only skins on them.

const SURF := [
	Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
	Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1),
]
const FACES := [[5, 4, 7, 6], [0, 1, 2, 3], [1, 5, 6, 2], [4, 0, 3, 7], [3, 2, 6, 7], [4, 5, 1, 0]]
const NORMALS := [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]

var solid := SurfaceTool.new()
var glass := SurfaceTool.new()

func _init() -> void:
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)

# Palette: night city, varied per bay, no grey slab.
const BRICK := Color("#5a4250")
const PLASTER := Color("#7a6a58")
const TEAL_TILE := Color("#2e5a5e")
const CHARCOAL := Color("#232936")
const STEEL := Color("#4a5568")
const SILL := Color("#8b97a5")
const CREAM := Color("#d8c9a3")
const RUST := Color("#8a4b32")
const GLASS_WARM := Color("#c98a3d")
const GLASS_COOL := Color("#3d7a8c")
const GLASS_DARK := Color("#1d2c3a")
const NEON_TEAL := Color("#35e0c8")
const NEON_AMBER := Color("#ffb347")
const NEON_PINK := Color("#ff5c8a")

func block(at: Vector3, dim: Vector3, color: Color, glazed := false) -> void:
	var stream := glass if glazed else solid
	var half := dim * 0.5
	for face in range(6):
		var indexes: Array = FACES[face]
		for i in [0, 1, 2, 0, 2, 3]:
			stream.set_normal(NORMALS[face])
			stream.set_color(color)
			stream.add_vertex(at + SURF[indexes[i]] * half)

## One framed window: recess frame, mullions, sill, lit or dark glass.
func window_unit(cx: float, cy: float, z: float, w: float, h: float, lit: Color) -> void:
	block(Vector3(cx, cy, z), Vector3(w + 0.14, h + 0.14, 0.05), CHARCOAL)
	block(Vector3(cx, cy, z + 0.035), Vector3(w, h, 0.03), lit, true)
	block(Vector3(cx, cy, z + 0.055), Vector3(0.05, h, 0.02), STEEL)
	block(Vector3(cx, cy, z + 0.055), Vector3(w, 0.05, 0.02), STEEL)
	block(Vector3(cx, cy - h * 0.5 - 0.10, z + 0.03), Vector3(w + 0.24, 0.07, 0.10), SILL)
	block(Vector3(cx, cy + h * 0.5 + 0.11, z + 0.02), Vector3(w + 0.20, 0.08, 0.07), STEEL)

## Shopfront bay: big escaparate, door with frame + step, sign band, awning.
func shop_bay(cx: float, z: float, wall: Color, neon: Color, door_side: float) -> void:
	# Wall skin panel so the grey box reads as a real material.
	block(Vector3(cx, 1.73, z), Vector3(2.56, 3.46, 0.04), wall)
	# Sign band + neon strip (emissive-look color in glass batch).
	block(Vector3(cx, 3.08, z + 0.05), Vector3(2.40, 0.42, 0.06), CHARCOAL)
	block(Vector3(cx, 3.08, z + 0.09), Vector3(2.24, 0.16, 0.03), neon, true)
	block(Vector3(cx, 2.83, z + 0.06), Vector3(2.40, 0.05, 0.05), STEEL)
	# Awning slab, slight overhang, still behind walkway edge.
	block(Vector3(cx, 2.62, z + 0.07), Vector3(2.36, 0.06, 0.14), RUST if door_side < 0.0 else TEAL_TILE)
	# Escaparate with mullions and interior shelf silhouettes.
	var win_x := cx - door_side * 0.42
	block(Vector3(win_x, 1.55, z + 0.04), Vector3(1.52, 1.78, 0.05), CHARCOAL)
	block(Vector3(win_x, 1.55, z + 0.075), Vector3(1.38, 1.64, 0.03), GLASS_WARM, true)
	for i in range(3):
		block(Vector3(win_x - 0.46 + float(i) * 0.46, 1.55, z + 0.095), Vector3(0.045, 1.64, 0.02), STEEL)
	for shelf_y in [1.05, 1.55, 2.05]:
		block(Vector3(win_x, shelf_y, z + 0.09), Vector3(1.30, 0.035, 0.02), CHARCOAL)
	block(Vector3(win_x, 0.60, z + 0.05), Vector3(1.56, 0.10, 0.09), SILL)
	# Entry door: frame, glazed leaf, handle, step, wall lamp dot.
	var door_x := cx + door_side * 0.92
	block(Vector3(door_x, 1.12, z + 0.04), Vector3(0.78, 2.24, 0.06), CHARCOAL)
	block(Vector3(door_x, 1.12, z + 0.075), Vector3(0.64, 2.10, 0.03), TEAL_TILE if door_side < 0.0 else BRICK)
	block(Vector3(door_x, 1.62, z + 0.095), Vector3(0.44, 0.86, 0.02), GLASS_COOL, true)
	block(Vector3(door_x - door_side * 0.22, 1.05, z + 0.10), Vector3(0.035, 0.34, 0.03), SILL)
	block(Vector3(door_x, 0.035, z + 0.07), Vector3(0.90, 0.07, 0.14), SILL)
	block(Vector3(door_x + door_side * 0.52, 2.38, z + 0.06), Vector3(0.10, 0.14, 0.06), NEON_AMBER, true)

func build_side(side: float) -> void:
	# Existing wall: center x=side*11.32, width 7.92, front z=8.86, h=3.46.
	var z := 8.88
	var walls := [BRICK, PLASTER, TEAL_TILE]
	var neons := [NEON_TEAL, NEON_AMBER, NEON_PINK]
	for bay in range(3):
		var cx := side * (8.72 + float(bay) * 2.60)
		shop_bay(cx, z, walls[bay], neons[bay], -side if bay % 2 == 0 else side)
	# Cornice + base skirting along the whole front.
	block(Vector3(side * 11.32, 3.42, z + 0.04), Vector3(7.92, 0.14, 0.10), SILL)
	block(Vector3(side * 11.32, 0.14, z + 0.03), Vector3(7.92, 0.28, 0.07), CHARCOAL)
	# Second story above the cornice: skin + framed windows, varied lit/dark.
	# Sits behind the front plane (z=8.80), unreachable, building reads taller.
	block(Vector3(side * 11.32, 4.42, 8.80), Vector3(7.92, 1.86, 0.10), BRICK.darkened(0.18))
	block(Vector3(side * 11.32, 5.40, 8.84), Vector3(8.04, 0.14, 0.16), CHARCOAL)
	var lit_cycle := [GLASS_WARM, GLASS_DARK, GLASS_COOL, GLASS_DARK, GLASS_WARM, GLASS_DARK]
	for i in range(6):
		window_unit(side * (8.05 + float(i) * 1.31), 4.42, 8.86, 0.72, 1.06, lit_cycle[i])
	# Pilasters between bays.
	for px in [7.42, 10.02, 12.62, 15.22]:
		block(Vector3(side * px, 1.73, z + 0.03), Vector3(0.22, 3.46, 0.08), STEEL)

static func spawn(parent: Node) -> void:
	if parent.has_node("MuseFacadesPRUEBA"):
		return
	var node: Node3D = (load("res://levels/muse_facades.gd") as GDScript).new()
	node.name = "MuseFacadesPRUEBA"
	parent.add_child(node)
	node.build_side(-1.0)
	node.build_side(1.0)
	node.finish()

func finish() -> void:
	var solid_mat := StandardMaterial3D.new()
	solid_mat.vertex_color_use_as_albedo = true
	solid_mat.roughness = 0.85
	var solid_inst := MeshInstance3D.new()
	solid_inst.name = "FacadeSolid"
	solid_inst.mesh = solid.commit()
	solid_inst.material_override = solid_mat
	solid_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(solid_inst)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.vertex_color_use_as_albedo = true
	glass_mat.roughness = 0.25
	glass_mat.metallic = 0.1
	glass_mat.emission_enabled = true
	glass_mat.emission = Color.WHITE
	glass_mat.emission_energy_multiplier = 0.55
	# Vertex color drives emission too via albedo texture-less multiply trick:
	glass_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	var glass_inst := MeshInstance3D.new()
	glass_inst.name = "FacadeGlassNeon"
	glass_inst.mesh = glass.commit()
	glass_inst.material_override = glass_mat
	glass_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass_inst)
	set_process(false)
