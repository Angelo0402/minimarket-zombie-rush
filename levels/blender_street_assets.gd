extends Node3D
## Blender street props (Muse lane): sedan/pickup cars + cobra streetlights.
## GLBs built on Angelo's PC by tools/build_blender_street_assets.py.
## Decorative + local-only: deterministic placement, zero network sync.
## Animations: alarm sway + door creak (GLB), hazard blink, light flicker.

const SEDAN := preload("res://art/props/car_sedan.glb")
const PICKUP := preload("res://art/props/car_pickup.glb")
const STREETLIGHT := preload("res://art/props/streetlight.glb")
const Self := preload("res://levels/blender_street_assets.gd")

var kind := ""
var alarm_on := false
var flickers := false
var base_energy := 0.0
var phase := 0.0
var _hazards: Array[Node3D] = []
var _anim: AnimationPlayer
var _light: OmniLight3D
var _led_mat: StandardMaterial3D
var _t := 0.0

static func spawn_car(parent: Node, at: Vector3, tint: Color, reverse: bool, pickup: bool) -> Node3D:
	var node: Node3D = Self.new()
	node.kind = "pickup" if pickup else "sedan"
	parent.add_child(node)
	node.position = at
	node.rotation.y = PI if reverse else 0.0
	var model: Node3D = (PICKUP if pickup else SEDAN).instantiate()
	node.add_child(model)
	node._paint(model, tint)
	node._collect(model)
	return node

static func spawn_streetlight(parent: Node, at: Vector3, yaw: float, light: OmniLight3D, flicker: bool) -> Node3D:
	var node: Node3D = Self.new()
	node.kind = "streetlight"
	node.flickers = flicker
	node.phase = absf(at.x * 1.7 + at.z * 0.9)
	parent.add_child(node)
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * 0.62
	var model: Node3D = STREETLIGHT.instantiate()
	node.add_child(model)
	node._light = light
	if light:
		node.base_energy = light.light_energy
	for mesh in node._meshes(model):
		if mesh.name.begins_with("led_panel"):
			var m: Material = mesh.get_surface_override_material(0)
			if m == null and mesh.mesh:
				m = mesh.mesh.surface_get_material(0)
			if m:
				node._led_mat = m.duplicate()
				mesh.set_surface_override_material(0, node._led_mat)
	return node

func _meshes(root_node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _paint(model: Node, tint: Color) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = 0.35
	paint.metallic = 0.15
	for mesh in _meshes(model):
		var m: Material = null
		if mesh.mesh and mesh.mesh.get_surface_count() > 0:
			m = mesh.mesh.surface_get_material(0)
		if m and m.resource_name == "paint":
			mesh.set_surface_override_material(0, paint)

func _collect(model: Node) -> void:
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is AnimationPlayer:
			_anim = n
		if n is Node3D and n.name.begins_with("hazard"):
			_hazards.append(n)
			n.visible = false
		for c in n.get_children():
			stack.append(c)
	if _anim:
		for anim_name in _anim.get_animation_list():
			if anim_name.contains("door_creak"):
				_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
				_anim.play(anim_name)

func set_alarm(on: bool) -> void:
	alarm_on = on
	if not on:
		for h in _hazards:
			h.visible = false
	if _anim:
		for anim_name in _anim.get_animation_list():
			if anim_name.contains("alarm_sway"):
				if on:
					_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
					_anim.play(anim_name)
				elif _anim.current_animation == anim_name:
					_anim.stop()

func _process(dt: float) -> void:
	_t += dt
	if kind == "streetlight":
		if not flickers:
			return
		# Irregular flicker: mostly steady, two short dips every ~5 s.
		var cyc := fmod(_t + phase, 5.3)
		var level := 1.0
		if cyc > 4.55 and cyc < 4.64:
			level = 0.25
		elif cyc > 4.78 and cyc < 4.90:
			level = 0.45
		elif cyc > 5.02 and cyc < 5.10:
			level = 0.7
		if _light:
			_light.light_energy = base_energy * level
		if _led_mat:
			_led_mat.emission_energy_multiplier = 3.0 * level
	elif alarm_on:
		var blink := fmod(_t, 0.5) < 0.27
		for h in _hazards:
			h.visible = blink
