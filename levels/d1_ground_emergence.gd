extends RefCounted
## A temporary entry pose; fight and navigation ownership resume on the same actor.
const ACTIVE := &"d1_ground_elapsed"
const DURATION := 1.12
const DEPTH := 1.93
static var rubble_mesh: BoxMesh
static var asphalt_chip: ArrayMesh
static var earth_material: StandardMaterial3D

static func begin(actor: Node3D) -> void:
	actor.set_meta(ACTIVE, 0.0)
	_pose(actor, 0.0)

# A low, irregular five-sided chip; one shared mesh, no physics or lights.
static func _chip() -> ArrayMesh:
	if asphalt_chip != null: return asphalt_chip
	var rim := [Vector3(-.5,0,-.25),Vector3(-.18,0,.48),Vector3(.42,0,.27),Vector3(.5,0,-.21),Vector3(.04,0,-.48)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rim.size():
		var a:Vector3=rim[i]
		var b:Vector3=rim[(i+1)%rim.size()]
		for point:Vector3 in [a,Vector3(.05,.52,-.04),b,a,b,Vector3(-.05,-.34,.02)]:
			st.add_vertex(point)
	st.generate_normals()
	asphalt_chip=st.commit()
	return asphalt_chip

static func _disturb_street(actor: Node3D) -> void:
	if rubble_mesh == null:
		rubble_mesh = BoxMesh.new()
		rubble_mesh.size = Vector3.ONE
		earth_material = StandardMaterial3D.new()
		earth_material.albedo_color = Color("#392b26")
		earth_material.roughness = 0.95
	var floor_break := Node3D.new()
	floor_break.name = "BrokenStreetSurface"
	actor.get_parent().add_child(floor_break)
	floor_break.global_position = actor.global_position
	for i in 7:
		var fragment := MeshInstance3D.new()
		fragment.mesh = _chip() if actor.has_meta(&"walker_visual") else rubble_mesh
		fragment.material_override = earth_material
		fragment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := float(i) * 2.39996
		var side := Vector3(cos(angle),0,sin(angle))
		fragment.position = side * (0.17 + float(i % 3) * 0.14)
		fragment.position.y = -0.03
		fragment.scale = Vector3(0.26,0.07,0.18) if i < 5 else Vector3(0.15,0.08,0.12)
		fragment.rotation.y = angle
		floor_break.add_child(fragment)
		var t := floor_break.create_tween()
		t.tween_interval(0.18 + i * 0.018)
		t.tween_property(fragment,"position",fragment.position + side * 0.14 + Vector3.UP*0.13,0.15).set_ease(Tween.EASE_OUT)
		t.tween_property(fragment,"position:y",0.013,0.25).set_ease(Tween.EASE_IN)
	var cleanup := floor_break.create_tween()
	cleanup.tween_interval(4.5)
	cleanup.tween_property(floor_break,"scale:y",0.01,0.35)
	cleanup.tween_callback(floor_break.queue_free)

static func step(actor: Node3D, dt: float) -> bool:
	if not actor.has_meta(ACTIVE):
		return false
	var previous := float(actor.get_meta(ACTIVE))
	if previous <= 0.0 and dt > 0.0:
		_disturb_street(actor)
	var elapsed := minf(DURATION, previous + maxf(0.0, dt))
	_pose(actor, elapsed / DURATION)
	if elapsed >= DURATION:
		actor.remove_meta(ACTIVE)
	else:
		actor.set_meta(ACTIVE, elapsed)
	return true

static func _pose(actor: Node3D, t: float) -> void:
	var body := actor.get_node("Body") as Node3D
	var head := body.get_node("Head") as Node3D
	var left := body.get_node("ArmL") as Node3D
	var right := body.get_node("ArmR") as Node3D
	var leg_l := actor.get_node("LegL") as Node3D
	var leg_r := actor.get_node("LegR") as Node3D
	var sink := -DEPTH * (1.0 - smoothstep(0.08, 0.96, t))
	var brace := smoothstep(0.08, 0.36, t) * (1.0 - smoothstep(0.48, 0.88, t))
	var pull := smoothstep(0.28, 0.57, t) * (1.0 - smoothstep(0.63, 1.0, t))
	body.position.y = sink
	body.position.z = 0.15 * pull
	body.rotation = Vector3(0.54 * pull, -0.20 * brace, 0.16 * brace)
	head.rotation = Vector3(-0.36 * pull, 0.0, -0.12 * brace)
	left.rotation = Vector3(-2.38 * brace - 0.72 * pull, 0.0, -0.24 * brace)
	right.rotation = Vector3(-1.78 * pull, 0.0, 0.25 * pull)
	leg_l.position.y = 0.65 + sink
	leg_r.position.y = 0.65 + sink
	leg_l.rotation.x = -0.48 * pull
	leg_r.rotation.x = 0.33 * pull
