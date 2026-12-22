extends RefCounted
## Pure presentation. One bounded four-mesh effect per orb; caller owns lifetime.
## Local -Z is travel, +Z is the trailing plume. No light, timer or process.
static var _sphere: SphereMesh
static var _palette: Array[StandardMaterial3D] = []

static func _prepare() -> void:
	if _sphere != null:
		return
	_sphere = SphereMesh.new()
	_sphere.radius = 0.5
	_sphere.height = 1.0
	_sphere.radial_segments = 10
	_sphere.rings = 4
	for color in [Color(1.0,0.82,0.29), Color(1.0,0.30,0.025), Color(0.84,0.075,0.015)]:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.35
		_palette.append(mat)

static func build() -> Node3D:
	_prepare()
	var root := Node3D.new()
	root.name = "ForemanFireArt"
	for i in range(4):
		var part := MeshInstance3D.new()
		part.name = ["Core", "Mantle", "Plume", "Cinder"][i]
		part.mesh = _sphere
		part.material_override = _palette[[0,1,2,0][i]]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(part)
	pose(root, "charge", 0.0)
	return root

static func pose(root: Node3D, phase: String, progress: float) -> void:
	if not is_instance_valid(root) or root.get_child_count() < 4:
		return
	var t := clampf(progress,0.0,1.0)
	var core := root.get_child(0) as Node3D
	var mantle := root.get_child(1) as Node3D
	var plume := root.get_child(2) as Node3D
	var ember := root.get_child(3) as Node3D
	var size := 1.0
	var trail := 1.0
	var spread := 0.0
	match phase:
		"charge":
			size = lerpf(0.14,1.04,t)
			trail = 0.34
		"launch":
			size = lerpf(1.45,1.0,t)
			trail = lerpf(0.60,1.0,t)
		"impact":
			size = lerpf(1.25,0.01,t*t)
			spread = t * 0.62
			trail = 0.28
	var flicker := 1.0 + 0.08 * sin(t*TAU*4.0)
	core.position = Vector3(0,0,-0.13) * size
	core.scale = Vector3(0.27,0.25,0.30) * size
	mantle.position = Vector3(spread*0.65,0.014,0.02*size)
	mantle.scale = Vector3(0.38,0.36,0.42) * size
	plume.position = Vector3(-spread,0.02*size,0.22*trail*size)
	plume.scale = Vector3(0.26,0.25,0.59*trail) * size * flicker
	ember.position = Vector3(0.07*size,0.06*size+spread,0.50*trail*size)
	ember.scale = Vector3(0.06,0.07,0.17*trail) * size
