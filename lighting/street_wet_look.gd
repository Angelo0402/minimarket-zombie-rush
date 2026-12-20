extends RefCounted

const WET_ASPHALT := preload("res://lighting/wet_lane.gdshader")
const NIGHT_SKY := preload("res://lighting/street_night_sky.gdshader")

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
	environment.ambient_light_color = Color("#9eb9ed")
	environment.ambient_light_energy = 0.71
	environment.fog_enabled = true
	environment.fog_light_color = Color("#32476d")
	environment.fog_density = 0.013
	environment.fog_sky_affect = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.10
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_strength = 0.8
	environment.glow_bloom = 0.07
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.07
	environment.adjustment_saturation = 1.12

	_lamp(look, Vector3(-10.5, 2.3, 10.38), Color("#ffc376"), 4.2, 7.8, 0.90)
	_lamp(look, Vector3(-0.3, 2.48, 9.86), Color("#4ed9ff"), 3.4, 7.8, 0.90)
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

static func _lamp(parent: Node3D, pos: Vector3, color: Color, energy: float, range_: float, attenuation: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = range_
	lamp.omni_attenuation = attenuation
	parent.add_child(lamp)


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
