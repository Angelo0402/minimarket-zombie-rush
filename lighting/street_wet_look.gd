extends RefCounted

const WET_ASPHALT := preload("res://lighting/wet_lane.gdshader")
const NIGHT_SKY := preload("res://lighting/street_night_sky.gdshader")
const RAIN := preload("res://lighting/night_district_rain.gdshader")
const RAIN_COUNT := 240
const OPEN_AT := Vector3(-3.9, 1.92, 9.38) # mounted on left window glass, cosmetic only

## Cheap ticker: rain clock + neon breathing. No lights, no shadows, no collision.
class Ticker:
	extends Node3D
	var rain_material: ShaderMaterial
	var neon_materials: Array[StandardMaterial3D] = []
	var clock := 0.0
	func _process(delta: float) -> void:
		clock = fmod(clock + delta, 10000.0)
		if rain_material:
			rain_material.set_shader_parameter("rain_clock", clock)
		# Subtle mains hum, never a strobe: +-8% around base emission.
		var hum := 1.0 + 0.08 * sin(clock * 7.3) + 0.04 * sin(clock * 23.7)
		for m in neon_materials:
			m.emission_energy_multiplier = float(m.get_meta("base_energy")) * hum


# Apply only to wave-mode Minimarket Street; does not contribute map colliders.
static func apply(level: Node3D, world: WorldEnvironment) -> void:
	if not is_instance_valid(level) or not is_instance_valid(world) or not is_instance_valid(world.environment):
		return
	if level.get_node_or_null("StreetWetLook") != null:
		return
	var look := Node3D.new()
	look.name = "StreetWetLook"
	level.add_child(look)

	var environment := world.environment
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = NIGHT_SKY
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	# Humano2-luz: ambient was still washing the frame blue (#5f7fb8 @ 0.46
	# overrode shop grade, applied after build_room) - desaturate + darken so
	# cyan door/coolers vs orange shelves vs red OPEN carry contrast, hero dark.
	# ACES + contrast/saturation on the 3D image only (HUD canvas untouched).
	environment.ambient_light_color = Color("#36445c")
	environment.ambient_light_energy = 0.30
	environment.fog_enabled = true
	environment.fog_light_color = Color("#0e1726")
	environment.fog_density = 0.011
	environment.fog_sky_affect = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.16
	environment.adjustment_saturation = 1.22

	_lamp(look, Vector3(-10.5, 2.3, 10.38), Color("#ffc376"), 4.2, 7.8, 0.90)
	# Existing doorway cyan, boosted so rain light spills onto the wet tile
	# inside the threshold. Same light, no new shadow map.
	var doorway := _lamp(look, Vector3(-0.3, 2.48, 9.86), Color("#35d5ff"), 4.6, 8.6, 0.90)
	doorway.name = "DoorwayCyanGlow"
	_lamp(look, Vector3(8.5, 4.7, 17.0), Color("#769aff"), 2.7, 13.0, 1.25)
	for x in [-5.43, 5.43]:
		_road_pool(look, float(x))

	var ground := MeshInstance3D.new()
	ground.name = "WetAsphaltHighlights"
	var plane := PlaneMesh.new()
	plane.size = Vector2(28.5, 21.5)
	ground.mesh = plane
	ground.position = Vector3(0, 0.019, 20.5)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = WET_ASPHALT
	ground.material_override = material
	look.add_child(ground)
	_open_neon(look)
	_rain(look)

static func _lamp(parent: Node3D, pos: Vector3, color: Color, energy: float, range_: float, attenuation: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = range_
	lamp.omni_attenuation = attenuation
	lamp.shadow_enabled = false
	parent.add_child(lamp)
	return lamp


static func _road_pool(parent: Node3D, x: float) -> void:
	var pool := SpotLight3D.new()
	pool.position = Vector3(x, 3.38, 12.5)
	pool.light_color = Color("#ffab60")
	pool.light_energy = 4.9
	pool.spot_range = 7.1
	pool.spot_angle = 44.0
	pool.spot_attenuation = 1.10
	pool.spot_angle_attenuation = 1.30
	parent.add_child(pool)
	pool.look_at(pool.global_position + Vector3(0.0, -3.38, 1.15), Vector3.BACK)

static func _neon(parent: Node3D, pos: Vector3, size: Vector3, color: Color, energy: float, ticker: Ticker) -> void:
	var tube := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	tube.mesh = mesh
	tube.position = pos
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.set_meta("base_energy", energy)
	tube.material_override = m
	parent.add_child(tube)
	ticker.neon_materials.append(m)

static func _open_neon(look: Node3D) -> void:
	# Photo target: cyan OPEN + orange underline in the window, wet street below.
	# Mounted plate + hangers on the existing glass; no wall/door/collision change,
	# no floating letters (sign hardware touches the window frame).
	var ticker := Ticker.new()
	ticker.name = "NightArteTicker"
	look.add_child(ticker)
	var sign := Node3D.new()
	sign.name = "OpenNeon"
	sign.position = OPEN_AT
	look.add_child(sign)
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(1.52, 0.56, 0.035)
	plate.mesh = plate_mesh
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.03, 0.06, 0.10, 0.82)
	plate_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate_mat.roughness = 0.35
	plate.material_override = plate_mat
	sign.add_child(plate)
	# Hangers up to the window top frame (y 2.21 world).
	for x in [-0.58, 0.58]:
		_neon(sign, Vector3(x, 0.36, -0.01), Vector3(0.022, 0.20, 0.022), Color("#1c2733"), 0.0, ticker)
	var cyan := Color("#37e6ff")
	var orange := Color("#ff8a2a")
	# Cyan border tube + orange underline tube.
	_neon(sign, Vector3(0, 0.255, 0.03), Vector3(1.44, 0.035, 0.035), cyan, 2.4, ticker)
	_neon(sign, Vector3(0, -0.255, 0.03), Vector3(1.44, 0.035, 0.035), orange, 2.4, ticker)
	for x in [-0.72, 0.72]:
		_neon(sign, Vector3(x, 0, 0.03), Vector3(0.035, 0.51, 0.035), cyan, 2.4, ticker)
	var label := Label3D.new()
	label.text = "OPEN"
	label.position = Vector3(0, 0.015, 0.045)
	label.font_size = 96
	label.pixel_size = 0.0038
	label.modulate = Color("#bffcff")
	label.outline_size = 10
	label.outline_modulate = Color("#0aa8c8")
	label.shaded = false
	label.no_depth_test = false
	sign.add_child(label)
	# Orange neon strip along the facade band above both windows (photo horizon line).
	_neon(look, Vector3(0, 2.66, 9.20), Vector3(12.4, 0.045, 0.045), orange, 1.9, ticker)
	_neon(look, Vector3(0, 2.76, 9.20), Vector3(12.4, 0.028, 0.028), cyan, 1.5, ticker)
	look.set_meta("ticker", ticker)

static func _rain(look: Node3D) -> void:
	# One MultiMesh draw, shader-animated (same proven shader as Night District).
	# Field is fixed over the street in front of the shop; no per-frame CPU work
	# beyond one uniform. 240 thin quads, no shadows: 60fps-safe on mobile.
	var ribbon := QuadMesh.new()
	ribbon.size = Vector2(0.030, 0.68)
	var set := MultiMesh.new()
	set.transform_format = MultiMesh.TRANSFORM_3D
	set.use_custom_data = true
	set.mesh = ribbon
	set.instance_count = RAIN_COUNT
	set.custom_aabb = AABB(Vector3(-16.0, -0.4, 2.0), Vector3(32.0, 11.0, 32.0))
	var random := RandomNumberGenerator.new()
	random.seed = 20261220
	var slant := Basis.from_euler(Vector3(-0.58, 0.22, -0.28))
	for i in RAIN_COUNT:
		var p := Vector3(random.randf_range(-14.0, 14.0), 0.0, random.randf_range(-14.0, 14.0))
		set.set_instance_transform(i, Transform3D(slant, p))
		set.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf_range(0.45, 0.95), 1.0))
	var display := MultiMeshInstance3D.new()
	display.name = "StreetRain"
	display.multimesh = set
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = RAIN
	material.set_shader_parameter("field_center", Vector2(0.0, 15.5))
	display.material_override = material
	look.add_child(display)
	var ticker: Ticker = look.get_meta("ticker")
	if ticker:
		ticker.rain_material = material
