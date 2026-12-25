extends DirectionalLight3D
## Local exterior moon fill. Does not change the sky, environment, shadow atlas,
## global filter quality or other artists' lights. PCF uses the project's filter;
## do not opt into expensive angular-distance/contact-hardening shadows here.
const NODE_NAME := &"DotSoftMoonShadows"
var _level: Node3D
var _active := false

static func install(level: Node3D, profile: String = "balanced") -> DirectionalLight3D:
	if not is_instance_valid(level):
		return null
	var moon = level.get_node_or_null(NodePath(String(NODE_NAME)))
	var enabled_profile := profile.to_lower() in ["balanced", "quality", "high"]
	if moon == null:
		if not enabled_profile:
			return null
		moon = new()
		moon.name = NODE_NAME
		moon._level = level
		level.add_child(moon)
	elif moon.get_script() != load("res://lighting/dot_soft_shadows.gd"):
		return null # Never replace an unrelated designer node with the same name.
	moon.configure(profile)
	return moon

func configure(profile: String) -> void:
	var high := profile.to_lower() in ["quality", "high"]
	_active = high or profile.to_lower() == "balanced"
	sky_mode = SKY_MODE_LIGHT_ONLY
	rotation_degrees = Vector3(-51, -34, 0)
	light_color = Color("#c1d3ff")
	light_energy = 0.20
	light_angular_distance = 0.0
	light_specular = 0.25
	light_volumetric_fog_energy = 0.0
	directional_shadow_mode = SHADOW_ORTHOGONAL
	directional_shadow_max_distance = 30.0 if high else 18.0
	directional_shadow_fade_start = 0.75
	shadow_blur = 1.25 if high else 1.0
	shadow_bias = 0.08
	shadow_normal_bias = 1.2
	shadow_enabled = _active
	_sync_visibility()
	set_process(_active)

func _process(_delta: float) -> void:
	_sync_visibility()

func _sync_visibility() -> void:
	var exterior := _active and is_instance_valid(_level)
	if exterior and _level.has_method("tower_floor_id"):
		var floor_id := int(_level.call("tower_floor_id"))
		exterior = floor_id == 1 or floor_id == 5
	if visible != exterior:
		visible = exterior
