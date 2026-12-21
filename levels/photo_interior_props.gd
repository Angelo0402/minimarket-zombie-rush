extends RefCounted
## Photo-reference interior density (Angelo 2026-12-20): dense snack shelves
## on +x, glass drink coolers on -x, red OPEN neon + broken window on the
## door wall, floor props and wet streaks. Facing the door (+z) this reads
## shelves-left / coolers-right like the reference photo.
## Visual only: MultiMesh batches, no map_boxes, no collision. Tall props
## stay inside the existing fixture footprints (|x| >= 3.4) or on walls /
## ceiling, so the center fighting lane and door lane stay clear. Flat
## floor dressing is <= 0.04 high and walkable-looking, never blocking.

const COLORS: Dictionary = {
	"red": "#c22e2e", "orange": "#e07b2a", "gold": "#e5b83c", "green": "#4d9e4a",
	"lime": "#8fce4e", "blue": "#2e7fc2", "cyan": "#37c8e8", "purple": "#8a4fae",
	"pink": "#d95f9e", "cream": "#f0e2c4", "white": "#f4f1e8", "silver": "#b9c2c9",
	"dark": "#232a33", "steel": "#4a5766", "cardboard": "#a97c50",
	"cardboard_dark": "#7d5a38", "mat": "#1c2026", "glass": "#9fe8f5",
	"blood": "#5e1420", "wet_cyan": "#175263", "wet_amber": "#5c3a1a", "poster": "#31435e", "poster2": "#6e3a2e",
}
const GOODS := ["red", "gold", "blue", "purple", "green", "orange", "pink", "lime"]
const DRINKS := ["green", "red", "blue", "gold", "cyan", "orange", "lime", "purple"]

static func form(b: Array, key: String, p: Vector3, s: Vector3, yaw := 0.0, roll := 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
	b.append([Transform3D(basis.scaled_local(s), p), Color(COLORS[key])])

static func batch(root: Node3D, blocks: Array, part: String, glow: float) -> void:
	if blocks.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = blocks.size()
	for i in range(blocks.size()):
		mm.set_instance_transform(i, blocks[i][0])
		mm.set_instance_color(i, blocks[i][1])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.55
	if glow > 0.0:
		# Unshaded instance colors read as neon/glass glow at zero light cost.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var model := MultiMeshInstance3D.new()
	model.name = part
	model.multimesh = mm
	model.material_override = m
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(model)

static func shelf_density(b: Array, glow: Array) -> void:
	# +x snack racks (existing footprint x 4.55..5.7): second product row,
	# tall chip bags on top, yellow price rails, gap endcaps between racks.
	for rack in range(4):
		var z := 4.8 - float(rack) * 3.7
		for r in range(4):
			var y := 0.25 + float(r) * 0.54
			# Price rail along the shelf lip.
			form(glow, "gold", Vector3(4.50, y + 0.045, z), Vector3(0.03, 0.045, 3.30))
			for k in range(12):
				var tz := z - 1.46 + float(k) * 0.265
				# Back row of taller bags behind the existing front packs.
				var key: String = GOODS[(rack + r + k) % GOODS.size()]
				form(b, key, Vector3(5.18, y + 0.30, tz), Vector3(0.30, 0.46, 0.23))
				form(b, "cream", Vector3(5.02, y + 0.34, tz), Vector3(0.03, 0.16, 0.15))
		# Top-of-rack chip bag row, like the photo's stacked upper shelf.
		for k in range(9):
			var tz := z - 1.40 + float(k) * 0.35
			var key: String = GOODS[(rack * 3 + k) % GOODS.size()]
			form(b, key, Vector3(5.05, 2.62, tz), Vector3(0.42, 0.52, 0.30))
			form(b, "cream", Vector3(4.83, 2.62, tz), Vector3(0.03, 0.20, 0.18))
		form(b, "steel", Vector3(5.05, 2.34, z), Vector3(0.70, 0.06, 3.36))
	# Promo endcap stacks filling the gaps between racks (still x >= 4.5).
	for gap_z in [2.95, -0.75, -4.45]:
		for level in range(3):
			var y := 0.28 + float(level) * 0.52
			form(b, "cardboard" if level < 2 else "red",
				Vector3(5.15, y, float(gap_z)), Vector3(0.85, 0.50, 0.34))
			form(b, "cream", Vector3(4.71, y + 0.05, float(gap_z)), Vector3(0.03, 0.18, 0.22))

static func cooler_density(b: Array, glow: Array) -> void:
	# -x drink coolers (existing footprint x -6.7..-4.95): bottle rows with
	# necks/caps, glass sheen strips, door handles, lit header strip.
	for bay in range(6):
		var z := 5.2 - float(bay) * 1.95
		form(glow, "cyan", Vector3(-4.96, 2.52, z), Vector3(0.04, 0.10, 1.60))
		form(b, "dark", Vector3(-4.93, 1.30, z + 0.66), Vector3(0.05, 0.85, 0.06))
		# Diagonal-ish glass sheen: two thin vertical strips on the door face.
		form(glow, "glass", Vector3(-4.945, 1.45, z - 0.38), Vector3(0.015, 1.55, 0.10))
		form(glow, "glass", Vector3(-4.945, 1.45, z + 0.18), Vector3(0.015, 1.55, 0.05))
		for r in range(4):
			var y := 0.61 + float(r) * 0.445
			for k in range(7):
				var tz := z - 0.59 + float(k) * 0.195
				var key: String = DRINKS[(bay + r * 2 + k) % DRINKS.size()]
				# Bottle body + shoulder + cap in front of existing stock.
				form(b, key, Vector3(-4.99, y + 0.16, tz), Vector3(0.13, 0.27, 0.13))
				form(b, key, Vector3(-4.99, y + 0.325, tz), Vector3(0.08, 0.06, 0.08))
				form(b, "white" if k % 2 == 0 else "red",
					Vector3(-4.99, y + 0.37, tz), Vector3(0.09, 0.035, 0.09))
				form(b, "cream", Vector3(-4.915, y + 0.16, tz), Vector3(0.02, 0.11, 0.10))

static func door_wall(b: Array, glow: Array, root: Node3D) -> void:
	# Door wall z=9.03. Facing it: OPEN neon left (+x pier), broken window
	# right (-x opening), cyan door frame glow like the rainy photo doorway.
	for side in [-1.0, 1.0]:
		form(glow, "cyan", Vector3(side * 1.52, 1.55, 8.86), Vector3(0.07, 3.10, 0.07))
	form(glow, "cyan", Vector3(0, 3.14, 8.86), Vector3(3.10, 0.07, 0.07))
	# OPEN neon: red tube frame + label on the +x pier, mounted, not floating.
	form(b, "dark", Vector3(2.35, 2.32, 8.90), Vector3(1.30, 0.52, 0.06))
	form(glow, "red", Vector3(2.35, 2.56, 8.86), Vector3(1.24, 0.045, 0.03))
	form(glow, "red", Vector3(2.35, 2.08, 8.86), Vector3(1.24, 0.045, 0.03))
	for side in [-1.0, 1.0]:
		form(glow, "red", Vector3(2.35 + side * 0.62, 2.32, 8.86), Vector3(0.045, 0.52, 0.03))
	var sign := Label3D.new()
	sign.name = "OpenNeonInterior"
	sign.text = "OPEN"
	sign.position = Vector3(2.35, 2.32, 8.84)
	sign.rotation.y = PI
	sign.modulate = Color("#ff4a3c")
	sign.outline_size = 6
	sign.outline_modulate = Color("#7a0f08")
	sign.font_size = 64
	sign.pixel_size = 0.0055
	sign.shaded = false
	root.add_child(sign)
	# Posters on both piers + wall clock, all flat on the wall.
	form(b, "poster", Vector3(2.35, 1.35, 8.89), Vector3(0.95, 1.25, 0.04))
	form(b, "gold", Vector3(2.35, 1.78, 8.86), Vector3(0.80, 0.22, 0.03))
	form(b, "cream", Vector3(2.35, 1.28, 8.86), Vector3(0.70, 0.55, 0.03))
	form(b, "poster2", Vector3(-2.35, 1.55, 8.89), Vector3(0.95, 1.45, 0.04))
	form(b, "cyan", Vector3(-2.35, 2.02, 8.86), Vector3(0.80, 0.24, 0.03))
	form(b, "cream", Vector3(-2.35, 1.45, 8.86), Vector3(0.70, 0.70, 0.03))
	form(b, "white", Vector3(5.90, 2.85, 8.89), Vector3(0.52, 0.52, 0.05))
	form(b, "dark", Vector3(5.90, 2.92, 8.86), Vector3(0.045, 0.20, 0.03))
	form(b, "dark", Vector3(5.98, 2.85, 8.86), Vector3(0.16, 0.045, 0.03))
	# Broken window shards clinging to the -x opening edges (zombie entry
	# stays open in the middle; shards are visual, on the frame line).
	var shard_at := [
		[Vector3(-4.52, 2.05, 8.92), 0.5], [Vector3(-4.30, 2.14, 8.92), -0.4],
		[Vector3(-3.30, 2.10, 8.92), 0.35], [Vector3(-4.55, 1.55, 8.92), 0.9],
		[Vector3(-3.25, 1.35, 8.92), -0.8], [Vector3(-4.48, 0.95, 8.92), 0.6],
		[Vector3(-3.55, 0.86, 8.92), -0.5], [Vector3(-4.05, 2.16, 8.92), 0.2],
	]
	for entry in shard_at:
		form(glow, "glass", entry[0], Vector3(0.30, 0.42, 0.02), 0.0, float(entry[1]))
	# Fallen glass on the floor under that window, flat.
	for i in range(9):
		var gx := -4.45 + float(i % 3) * 0.42 + 0.07 * float(i / 3)
		var gz := 8.45 - float(i / 3) * 0.30
		form(glow, "glass", Vector3(gx, 0.015, gz), Vector3(0.26, 0.02, 0.18),
			float(i) * 0.7)

static func floor_props(b: Array, glow: Array) -> void:
	# Entrance mat (photo foreground), flat and walkable.
	form(b, "mat", Vector3(0, 0.02, 8.15), Vector3(2.30, 0.04, 1.15))
	for i in range(6):
		form(b, "steel", Vector3(0, 0.045, 7.72 + float(i) * 0.17), Vector3(2.14, 0.012, 0.05))
	# Wet neon streaks on the tile: cyan from coolers/door, amber from shelves.
	for i in range(7):
		var z := 6.4 - float(i) * 1.85
		form(glow, "wet_cyan", Vector3(-3.70 + 0.12 * float(i % 2), 0.012, z),
			Vector3(0.30, 0.015, 1.10))
		form(glow, "wet_amber", Vector3(3.75 - 0.10 * float(i % 2), 0.012, z - 0.8),
			Vector3(0.28, 0.015, 0.95))
	form(glow, "wet_cyan", Vector3(0.4, 0.012, 6.9), Vector3(0.80, 0.015, 0.60))
	# Fallen cans near fixture bases, clear of the center lane.
	var cans := [
		Vector3(4.05, 0.07, 3.4), Vector3(3.85, 0.07, -1.2), Vector3(-4.15, 0.07, 5.6),
		Vector3(-3.95, 0.07, 0.4), Vector3(4.10, 0.07, -5.9), Vector3(-4.20, 0.07, -3.8),
	]
	for i in range(cans.size()):
		form(b, "red" if i % 2 == 0 else "silver", cans[i],
			Vector3(0.13, 0.13, 0.30), float(i) * 0.9)
		form(b, "silver", cans[i] + Vector3(0, 0.005, 0), Vector3(0.135, 0.135, 0.05),
			float(i) * 0.9)
	# Flattened cardboard + dropped snack bags by the shelves.
	form(b, "cardboard", Vector3(3.95, 0.03, 6.15), Vector3(0.95, 0.05, 0.75), 0.35)
	form(b, "cardboard_dark", Vector3(3.95, 0.065, 6.15), Vector3(0.80, 0.02, 0.12), 0.35)
	for i in range(4):
		form(b, GOODS[i * 2], Vector3(4.15 - 0.16 * float(i), 0.05, 1.55 + 0.30 * float(i)),
			Vector3(0.30, 0.09, 0.24), float(i) * 0.8)
	# Crate stack by the cooler end + basket near the door pier (off-lane).
	for level in range(2):
		var y := 0.24 + float(level) * 0.47
		form(b, "blue" if level == 0 else "red", Vector3(-4.35, y, 7.05),
			Vector3(0.78, 0.45, 0.58))
		form(b, "dark", Vector3(-4.35, y + 0.10, 6.74), Vector3(0.62, 0.16, 0.03))
	for i in range(6):
		form(b, DRINKS[i], Vector3(-4.58 + 0.15 * float(i % 3), 1.02,
			6.92 + 0.24 * float(i / 3)), Vector3(0.11, 0.24, 0.11))
	form(b, "red", Vector3(3.55, 0.20, 7.55), Vector3(0.55, 0.38, 0.40))
	form(b, "dark", Vector3(3.55, 0.42, 7.55), Vector3(0.48, 0.06, 0.33))
	form(b, "gold", Vector3(3.48, 0.50, 7.50), Vector3(0.24, 0.16, 0.20), 0.4)
	# Dark blood smear near the broken window route, flat decal-style.
	form(b, "blood", Vector3(-2.85, 0.014, 6.55), Vector3(0.85, 0.018, 0.55), 0.5)
	form(b, "blood", Vector3(-2.30, 0.014, 6.05), Vector3(0.45, 0.018, 0.32), -0.3)
	form(b, "blood", Vector3(-3.30, 0.014, 5.95), Vector3(0.30, 0.018, 0.24), 0.9)

static func ceiling(b: Array, glow: Array) -> void:
	# Fluorescent tube fixtures like the photo ceiling, two rows.
	for x in [-2.3, 2.3]:
		for z in [-5.4, -1.8, 1.8, 5.4]:
			form(b, "steel", Vector3(float(x), 3.62, float(z)), Vector3(0.34, 0.07, 1.90))
			form(glow, "white", Vector3(float(x), 3.56, float(z)), Vector3(0.20, 0.045, 1.72))
			for dz in [-0.75, 0.75]:
				form(b, "dark", Vector3(float(x), 3.72, float(z) + dz), Vector3(0.05, 0.14, 0.05))

static func apply(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "PhotoInteriorProps"
	parent.add_child(root)
	var solid: Array = []
	var glow: Array = []
	shelf_density(solid, glow)
	cooler_density(solid, glow)
	door_wall(solid, glow, root)
	floor_props(solid, glow)
	ceiling(solid, glow)
	batch(root, solid, "PhotoInteriorSolid", 0.0)
	batch(root, glow, "PhotoInteriorGlow", 0.85)
