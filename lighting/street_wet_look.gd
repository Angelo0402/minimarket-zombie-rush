extends RefCounted

const STREET_SURFACE := preload("res://lighting/d1_street_surface.gdshader")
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

	# Mounted world surfaces only. The independently authored wet projection
	# remains the same one-pass mesh and is not regraded here.
	if level.mercer_north_open():
		_apply_road_surfaces(level)
	var environment := world.environment
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = NIGHT_SKY
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_color = Color("#a4bcee")
	environment.ambient_light_energy = 0.69
	environment.fog_enabled = true
	environment.fog_light_color = Color("#32476d")
	environment.fog_density = 0.013
	environment.fog_sky_affect = 0.0

	# Existing warm awning / cool threshold / blue street fixtures only. A
	# lower-energy threshold avoids washing silhouettes flat under the neon.
	_lamp(look, Vector3(-10.5, 2.3, 10.38), Color("#ffc997"), 4.0, 7.6, 1.02)
	_lamp(look, Vector3(-0.3, 2.48, 9.86), Color("#93cce9"), 3.0, 7.8, 0.91)
	_lamp(look, Vector3(8.5, 4.7, 17.0), Color("#87a5ec"), 2.6, 12.8, 1.22)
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

static func _apply_road_surfaces(level:Node3D)->void:
	for child in level.get_children():
		if not child is MeshInstance3D or not child.mesh is BoxMesh:
			continue
		var p:Vector3=child.position
		var size:Vector3=child.mesh.size
		var curb:=p.is_equal_approx(Vector3(0,-.04,10.4)) and size.is_equal_approx(Vector3(17.6,.08,2.75))
		var market_road:=p.is_equal_approx(Vector3(0,-.10,15.0)) and size.is_equal_approx(Vector3(18.8,.16,16.5))
		var mercer_approach:=p.is_equal_approx(Vector3(0,-.19,21.13)) and size.is_equal_approx(Vector3(31,.23,23))
		if not (curb or market_road or mercer_approach):
			continue
		var previous:=child.material_override as StandardMaterial3D
		if previous==null:
			continue
		var material:=ShaderMaterial.new()
		material.shader=STREET_SURFACE
		material.set_shader_parameter("is_sidewalk",curb)
		material.set_shader_parameter("pavement_color",previous.albedo_color)
		material.set_shader_parameter("base_roughness",previous.roughness)
		child.material_override=material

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
	pool.light_color = Color("#ffc18b")
	pool.light_energy = 4.6
	pool.spot_range = 7.1
	pool.spot_angle = 44.0
	pool.spot_attenuation = 1.10
	pool.spot_angle_attenuation = 1.30
	parent.add_child(pool)
	pool.look_at(pool.global_position + Vector3(0.0, -3.38, 1.15), Vector3.BACK)
