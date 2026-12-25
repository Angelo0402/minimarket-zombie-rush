extends Node3D
## Blender street props (Muse lane): sedan/pickup cars + cobra streetlights.
## GLBs built on Angelo's PC by tools/build_blender_street_assets.py.
## Decorative + local-only: deterministic placement, zero network sync.
## Animations: alarm sway + door creak (GLB), hazard blink, light flicker.

## "Generic passenger car pack" by Comrade1280, CC BY 4.0 (art/props/CREDITS.md).
## Angelo approved Pack 3 + shot alarm; extracted/normalized by
## tools/extract_pack3_cars.py (1.96 m wide, ground y=0, length along Z).
const SEDAN := preload("res://art/props/car_pack3_sedan.glb")
const HATCHBACK := preload("res://art/props/car_pack3_hatchback.glb")
const WAGON := preload("res://art/props/car_pack3_wagon.glb")
const PICKUP := preload("res://art/props/car_pack3_pickup.glb")
const CAR_CYCLE := [SEDAN, HATCHBACK, WAGON]
static var _car_index := 0
const STREETLIGHT := preload("res://art/props/streetlight.glb")
## "Apocalyptic City" by ruslans3d, CC BY 4.0 (see art/props/CREDITS.md).
## Optimized copy: textures capped at 512px, 3.41 MiB (raw was 14.5 MB).
const CITY := preload("res://art/props/apocalyptic_city.glb")
const Self := preload("res://levels/blender_street_assets.gd")
const MuseFacades := preload("res://levels/muse_facades.gd")
const DistritoV3 := preload("res://levels/distrito_v3.gd")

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
	var scene: PackedScene = PICKUP
	if not pickup:
		scene = CAR_CYCLE[_car_index % CAR_CYCLE.size()]
		_car_index += 1
	var model: Node3D = scene.instantiate()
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
	spawn_city(parent)
	MuseFacades.spawn(parent)
	DistritoV3.spawn(parent)
	if parent.has_method("is_open_world_run") and parent.is_open_world_run():
		preload("res://levels/open_world_expand.gd").build(parent)
	return node

## Apocalyptic City backdrop (PRUEBA): cherry-picked building pieces from the
## CC BY diorama, repositioned behind/around the minimarket, outside the
## playable area (no collision needed, nobody can reach them). The day sky
## dome, giant diagonal card, cyrillic scatter and street slab are dropped.
## Hooked into spawn_streetlight (first street build) so main.gd stays
## untouched; has_node guard = exactly one city per scene.
const CITY_SCALE := 0.045
const CITY_SLOTS := {
	"Object_27": [Vector3(-3, 0, -28), 0.0], # main tower 31.5 m
	"Object_16": [Vector3(-20, 0, -42), 0.0], # far tower 34.1 m
	"Object_17": [Vector3(10, 0, -46), 0.0], # facade row 36 m wide
	"Object_15": [Vector3(-21, 0, -25), 0.0], # medium building
	"Object_10": [Vector3(12, 0, -24), 0.0], # medium building
	"Object_23": [Vector3(19, 0, -22), 0.0], # narrow turret
	"Object_9": [Vector3(-27, 0, -2), PI * 0.5], # west flank, faces in
	"Object_25": [Vector3(28, 0, 0), -PI * 0.5], # east flank, faces in
	"Object_26": [Vector3(-16, 0, -14), 0.0], # low ruin
	"Object_14": [Vector3(18, 0, -13), 0.0], # low ruin
}

static func spawn_city(parent: Node) -> void:
	if parent.has_node("ApocalypticCityPRUEBA"):
		return
	var node: Node3D = Self.new()
	node.name = "ApocalypticCityPRUEBA"
	node.kind = "city"
	parent.add_child(node)
	node.set_process(false)
	var model: Node3D = CITY.instantiate()
	node.add_child(model)
	model.scale = Vector3.ONE * CITY_SCALE
	var mat_cache := {}
	for mesh in node._meshes(model):
		var slot: Array = CITY_SLOTS.get(mesh.name, [])
		if slot.is_empty():
			mesh.queue_free()
			continue
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node._city_night_material(mesh, mat_cache)
		mesh.reparent(node, true)
		var aabb: AABB = mesh.global_transform * mesh.get_aabb()
		var center := aabb.get_center()
		var target: Vector3 = slot[0]
		mesh.global_position += Vector3(target.x - center.x, -aabb.position.y, target.z - center.z)
		var yaw: float = slot[1]
		if yaw != 0.0:
			center = (mesh.global_transform * mesh.get_aabb()).get_center()
			mesh.global_transform = Transform3D(Basis(Vector3.UP, yaw), center) \
				* Transform3D(Basis.IDENTITY, -center) * mesh.global_transform
	model.queue_free()

## The GLB is unlit with baked daylight; convert to shaded night material
## (cold tint + faint albedo emission) so fog/neon integrate it. No new lights.
func _city_night_material(mesh: MeshInstance3D, cache: Dictionary) -> void:
	if mesh.mesh == null:
		return
	for surface in mesh.mesh.get_surface_count():
		var src: Material = mesh.mesh.surface_get_material(surface)
		if src == null:
			continue
		if not cache.has(src):
			var m: Material = src.duplicate()
			if m is StandardMaterial3D:
				var sm := m as StandardMaterial3D
				var alpha_blend := sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
					or sm.albedo_color.a < 0.99
				sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				sm.albedo_color = Color(0.42, 0.50, 0.62, sm.albedo_color.a)
				sm.roughness = 0.88
				sm.metallic = 0.0
				sm.metallic_specular = 0.30
				sm.emission_enabled = true
				sm.emission = Color(0.35, 0.43, 0.55)
				sm.emission_texture = sm.albedo_texture
				sm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				sm.emission_energy_multiplier = 0.06 if alpha_blend else 0.12
				sm.rim_enabled = not alpha_blend
				sm.rim = 0.16
				sm.rim_tint = 0.70
				sm.disable_fog = false
			cache[src] = m
		mesh.set_surface_override_material(surface, cache[src])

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
	for mesh in _meshes(model):
		var m: Material = null
		if mesh.mesh and mesh.mesh.get_surface_count() > 0:
			m = mesh.mesh.surface_get_material(0)
		if m == null:
			continue
		if m.resource_name == "paint" or mesh.name.contains("_Body_"):
			# Pack3 body texture is already painted; tint would shift hue
			# (teal tint turned the yellow hatchback lime). Keep pack paint.
			var paint: Material = m.duplicate()
			if paint is StandardMaterial3D:
				var sm := paint as StandardMaterial3D
				sm.roughness = 0.38
				sm.metallic = 0.12
			mesh.set_surface_override_material(0, paint)
		elif mesh.name.contains("_Optics_"):
			# Hazard optics: own emissive copy, blinked by set_alarm/_process.
			var optic: Material = m.duplicate()
			if optic is StandardMaterial3D:
				var om := optic as StandardMaterial3D
				om.emission_enabled = true
				om.emission = Color("#ffb347")
				om.emission_energy_multiplier = 0.25
			mesh.set_surface_override_material(0, optic)
			_hazards.append(mesh)

func _collect(model: Node) -> void:
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is AnimationPlayer:
			_anim = n
		if n is Node3D and n.name.begins_with("hazard"):
			_hazards.append(n)
			n.visible = false
		# Pack3 optics stay visible; alarm blinks their emission instead.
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
			if h is MeshInstance3D:
				var om := (h as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
				if om:
					om.emission_energy_multiplier = 0.25
			else:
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
			if h is MeshInstance3D:
				var om := (h as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
				if om:
					om.emission_energy_multiplier = 2.6 if blink else 0.25
			else:
				h.visible = blink
