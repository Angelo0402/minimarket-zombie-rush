extends Node3D
## Isolated co-op map (PRUEBA): night arena, shoulder camera only.
## map_ready fires only after scene built + 2 physics frames rendered,
## so Loaded means the map is really playable, not a phase guess.
signal map_ready

const PaidDoor := preload("res://coop/paid_door.gd")
const Grenades := preload("res://coop/grenades.gd")
const Authority := preload("res://coop/authority.gd")
# Squad spawn: one shared staging marker, 4 collision-safe offsets,
# same spot for everyone (Dot staging rule). No duplicates on retry.
const SPAWN_CENTER := Vector3(0, 0, 3.2)
const SPAWN_OFFSETS: Array[Vector3] = [
	Vector3(-0.9, 0, 0), Vector3(-0.3, 0, 0.35),
	Vector3(0.3, 0, 0.35), Vector3(0.9, 0, 0)]

var ready_emitted := false
var paid_door: Node3D
var grenades: Node3D
# ONE wallet for the match (bloque7): door + grenades (+ barricades
# when placed) all bind this instance. Host sets match_id from the
# session before adding the map to the tree.
var match_id := "coop-map"
var authority
var spawn_markers: Array[MeshInstance3D] = []

static func spawn_position(seat_index: int) -> Vector3:
	return SPAWN_CENTER + SPAWN_OFFSETS[clampi(seat_index, 0, 3)]

func _ready() -> void:
	authority = Authority.new(match_id)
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
	# Squad spawn markers (4 seats, shared staging).
	for i in 4:
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.32
		cyl.bottom_radius = 0.32
		cyl.height = 0.04
		m.mesh = cyl
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.2, 0.9, 0.6)
		mm.emission_enabled = true
		mm.emission = Color(0.2, 0.9, 0.6)
		mm.emission_energy_multiplier = 0.7
		m.material_override = mm
		m.position = spawn_position(i) + Vector3(0, 0.02, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		spawn_markers.append(m)
	# One paid progression gate in the back wall line. Host logic in
	# paid_door.gd; rounds never auto-open it.
	paid_door = PaidDoor.new()
	paid_door.bind_authority(authority)
	paid_door.position = Vector3(0, 0, -5.7)
	add_child(paid_door)
	grenades = Grenades.new()
	grenades.bind_authority(authority)
	grenades.position = Vector3(-3.4, 0, -3.4)
	add_child(grenades)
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
