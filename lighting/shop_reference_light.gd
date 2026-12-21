extends RefCounted
## Interior night grade for the photographed shop (visual2-luz PRUEBA).
## Photo: dark blue interior, cyan doorway/coolers, orange shelf side, red
## OPEN neon, wet tile. Retints existing fixtures only; the single new light
## is the small shadowless red OPEN omni. No shadow maps, no collision.

const WetLook := preload("res://lighting/street_wet_look.gd")
# Front pier left of the doorway as seen from inside (screen-left = +x).
const OPEN_AT := Vector3(2.32, 2.38, 8.86)

static func apply(g: Node3D) -> void:
	for obj in g.get_children():
		if obj is OmniLight3D:
			var p: Vector3 = obj.position
			if absf(p.x + 4.65) < 0.01 and absf(p.y - 1.5) < 0.01:
				# Cooler bank: saturated cyan spill (photo right side).
				obj.light_color = Color("#2fd8ff")
				obj.light_energy = 2.35
				obj.omni_range = 5.4
				obj.omni_attenuation = 1.15
			elif absf(p.x - 2.3) < 0.01 and absf(p.y - 3.14) < 0.01:
				# Shelf-side ceiling run: warm orange (photo left side).
				obj.light_color = Color("#ff8f3d")
				obj.light_energy = 2.25
				obj.omni_range = 7.2
				obj.omni_attenuation = 1.10
			elif absf(p.x - 3.05) < 0.01 and absf(p.y - 2.50) < 0.01:
				obj.light_color = Color("#ff9a4a") # checkout amber pool
				obj.light_energy = 2.70
			elif absf(p.x + 2.70) < 0.01 and absf(p.y - 2.50) < 0.01:
				obj.light_color = Color("#7fd4e8") # rear cooler-side cyan
				obj.light_energy = 1.05
			elif absf(p.x + 1.55) < 0.01 and absf(p.y - 3.10) < 0.01:
				obj.light_color = Color("#cfeeff") # fluorescent cyan-white
				obj.light_energy = 1.05
	if g.has_node("ReferenceMarketArt/VM_cyan"):
		var strips: MultiMeshInstance3D = g.get_node("ReferenceMarketArt/VM_cyan")
		strips.material_override = g.mat(Color("#54e0ff"), .65, 1.55)
	for obj in g.get_children():
		if obj is MeshInstance3D and obj.mesh is BoxMesh:
			var p: Vector3 = obj.position
			var s: Vector3 = obj.mesh.size
			if p.x < -5.16 and p.x > -5.22 and s.y < .12 and p.y > .3 and p.y < 2.45:
				obj.material_override = g.mat(Color("#5f93a8"), .60, .12)
	_grade_fluorescent_tubes(g)
	# Split broad fills under the fluorescent rows, dimmer than before so
	# the cyan/orange pools keep contrast. No shadow maps.
	var cyan_fill: OmniLight3D = g.lamp(Vector3(-1.6, 3.47, 5.25), Color("#bfe9ff"), 0.42, 6.2)
	cyan_fill.omni_attenuation = 1.15
	var warm_fill: OmniLight3D = g.lamp(Vector3(1.6, 3.47, 0.05), Color("#ffb877"), 0.72, 6.2)
	warm_fill.omni_attenuation = 1.15
	_interior_open_neon(g)

## Tube meshes from the canopy fixtures: cyan-white over the coolers,
## dimmer warm-white over the shelves, as in the photo.
static func _grade_fluorescent_tubes(g: Node3D) -> void:
	var cyan_tube: StandardMaterial3D = g.mat(Color("#d8f6ff"), 0.6, 2.3)
	var warm_tube: StandardMaterial3D = g.mat(Color("#ffe2c4"), 0.6, 1.45)
	var stack: Array[Node] = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n.mesh is BoxMesh:
			var s: Vector3 = n.mesh.size
			var p: Vector3 = n.global_position
			if absf(s.x - 0.076) < 0.005 and absf(s.z - 2.54) < 0.01 and absf(p.y - 3.537) < 0.02:
				n.material_override = cyan_tube if p.x < 0.0 else warm_tube
		for c in n.get_children():
			stack.append(c)

## Red OPEN neon mounted on the front pier, facing into the shop.
## Reuses the street sign's tube + hum ticker; one small shadowless omni.
static func _interior_open_neon(g: Node3D) -> void:
	if g.get_node_or_null("InteriorOpenNeon") != null:
		return
	var ticker: Node3D = WetLook.Ticker.new()
	ticker.name = "InteriorOpenTicker"
	g.add_child(ticker)
	var sign := Node3D.new()
	sign.name = "InteriorOpenNeon"
	sign.position = OPEN_AT
	sign.rotation.y = PI # face into the shop (-z)
	g.add_child(sign)
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(1.30, 0.50, 0.035)
	plate.mesh = plate_mesh
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.05, 0.03, 0.05, 0.85)
	plate_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate_mat.roughness = 0.35
	plate.material_override = plate_mat
	sign.add_child(plate)
	var red := Color("#ff2a2a")
	WetLook._neon(sign, Vector3(0, 0.225, 0.03), Vector3(1.22, 0.032, 0.032), red, 3.3, ticker)
	WetLook._neon(sign, Vector3(0, -0.225, 0.03), Vector3(1.22, 0.032, 0.032), red, 3.3, ticker)
	for x in [-0.61, 0.61]:
		WetLook._neon(sign, Vector3(x, 0, 0.03), Vector3(0.032, 0.45, 0.032), red, 3.3, ticker)
	var label := Label3D.new()
	label.name = "OpenLabel"
	label.text = "OPEN"
	label.position = Vector3(0, 0.01, 0.045)
	label.font_size = 96
	label.pixel_size = 0.0034
	label.modulate = Color("#ff5a4a")
	label.outline_size = 12
	label.outline_modulate = Color("#c40f1e")
	label.shaded = false
	label.no_depth_test = false
	sign.add_child(label)
	var glow := OmniLight3D.new()
	glow.name = "InteriorOpenGlow"
	glow.position = OPEN_AT + Vector3(0, 0, -0.45)
	glow.light_color = Color("#ff3524")
	glow.light_energy = 1.40
	glow.omni_range = 3.4
	glow.omni_attenuation = 1.25
	glow.shadow_enabled = false
	g.add_child(glow)
