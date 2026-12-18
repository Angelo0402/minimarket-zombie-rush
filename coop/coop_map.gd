extends Node3D
## Isolated co-op map (PRUEBA): night arena, shoulder camera only.
## map_ready fires only after scene built + 2 physics frames rendered,
## so Loaded means the map is really playable, not a phase guess.
signal map_ready

var ready_emitted := false

func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0.6, 2.2, 6.0)
	cam.look_at_from_position(cam.position, Vector3(0, 1.2, 0))
	add_child(cam)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, -25, 0)
	moon.light_energy = 0.35
	add_child(moon)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.3, 0.45)
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.06, 0.1)
	env.environment = e
	add_child(env)
	_box(Vector3(16, 0.2, 12), Vector3(0, -0.1, 0), Color(0.12, 0.13, 0.18))
	_box(Vector3(16, 3, 0.4), Vector3(0, 1.5, -6), Color(0.2, 0.16, 0.22))
	_box(Vector3(4, 2.2, 0.4), Vector3(-5, 1.1, -2), Color(0.25, 0.2, 0.18))
	_box(Vector3(4, 2.2, 0.4), Vector3(5, 1.1, -2), Color(0.18, 0.22, 0.25))
	var neon := OmniLight3D.new()
	neon.position = Vector3(0, 3, -5)
	neon.light_color = Color(0.3, 0.8, 1.0)
	neon.omni_range = 9.0
	add_child(neon)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ready_emitted = true
	map_ready.emit()

func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	add_child(m)
