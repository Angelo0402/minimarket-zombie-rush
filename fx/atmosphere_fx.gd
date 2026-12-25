extends Node
## Mobile atmosphere pack for Zombie Rush. Autoload. Does not change the renderer.
## Native Mobile limits: no SSS, no SSR/planar probes, no volumetric fog.

const SssShader := preload("res://fx/sss_skin.gdshader")
const ReflectShader := preload("res://fx/wet_reflect.gdshader")
const CausticShader := preload("res://fx/caustics.gdshader")
const ShaftShader := preload("res://fx/fog_shaft.gdshader")
const CONFIG := "user://atmosphere_fx.cfg"
const REFLECT_LAYER := 2

var sss_on := true
var reflect_on := true
var caustics_on := true
var fog_on := true
var quality := 0 # 0 low, 1 high
var _scene_id := 0
var _scan := 0.0
var _root: Node3D
var _viewport: SubViewport
var _mirror: Camera3D
var _reflect_mat: ShaderMaterial
var _sheet: MeshInstance3D
var _wet_y := 0.02
var _skinned: Dictionary = {} # instance ID -> WeakRef; never retain departed actors

# These meshes live under AtmosphereFx for teardown, not under the surface
# or lamp they depict. Mirror inherited visibility as well as source lifetime.
class SourceBoundEffect extends MeshInstance3D:
	var _source: Node3D

	func follow(source: Node3D) -> void:
		_source = source
		source.visibility_changed.connect(_sync_visibility)
		source.tree_exiting.connect(_source_leaving)
		_sync_visibility()

	func _sync_visibility() -> void:
		visible = is_instance_valid(_source) and _source.is_visible_in_tree()

	func _source_leaving() -> void:
		hide()
		queue_free()

func _ready() -> void:
	_load()
	get_tree().node_added.connect(_skin_node_added)
	get_tree().node_removed.connect(_skin_node_removed)
	set_process(true)

func set_effect(effect: String, enabled: bool) -> void:
	match effect:
		"sss":
			sss_on = enabled
		"reflect":
			reflect_on = enabled
		"caustics":
			caustics_on = enabled
		"fog":
			fog_on = enabled
	_save()
	_rebuild()

func set_quality(level: int) -> void:
	quality = clampi(level, 0, 1)
	_save()
	_rebuild()

func status() -> Dictionary:
	return {
		"sss": sss_on,
		"reflect": reflect_on,
		"caustics": caustics_on,
		"fog": fog_on,
		"quality": quality,
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method")),
		"skinned": _skinned.size(),
		"shafts": _root.get_node_or_null("FogShafts").get_child_count() if _root and _root.has_node("FogShafts") else 0,
		"caustic_meshes": _root.get_node_or_null("Caustics").get_child_count() if _root and _root.has_node("Caustics") else 0,
		"planar": _viewport != null,
		"wet_sheet": _sheet != null and is_instance_valid(_sheet),
	}

func _process(dt: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene.get_instance_id() != _scene_id:
		_scene_id = scene.get_instance_id()
		_rebuild()
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.6
		if caustics_on:
			_build_caustics(scene)
		if fog_on:
			_build_shafts(scene)
		if reflect_on:
			_build_extra_wet(scene)
	_update_mirror()

func _rebuild() -> void:
	var scene := get_tree().current_scene
	if scene == null or not (scene is Node3D):
		return
	_clear_sss()
	if is_instance_valid(_root):
		var old := _root
		_root = null
		if old.get_parent():
			old.get_parent().remove_child(old)
		old.free()
	_root = Node3D.new()
	_root.name = "AtmosphereFx"
	scene.add_child(_root)
	_viewport = null
	_mirror = null
	_sheet = null
	_reflect_mat = null
	_apply_sss(scene)
	if reflect_on:
		_build_reflection(scene)
	if caustics_on:
		_build_caustics(scene)
	if fog_on:
		_build_shafts(scene)

func _remove_skin_overlay(mesh: MeshInstance3D) -> void:
	if is_instance_valid(mesh) and mesh.material_overlay is ShaderMaterial and (mesh.material_overlay as ShaderMaterial).shader == SssShader:
		mesh.material_overlay = null

func _clear_sss() -> void:
	for ref: WeakRef in _skinned.values():
		_remove_skin_overlay(ref.get_ref() as MeshInstance3D)
	_skinned.clear()

func _skin_node_added(node: Node) -> void:
	if sss_on and node is MeshInstance3D and _is_under_named(node, ["Operator", "WalkerWeightedVisual", "CharacterSkeleton", "AngeloCharacter"]):
		# Outfit builders finish binding the source materials in this same tick.
		call_deferred("_apply_new_skin", node.get_instance_id())

func _skin_node_removed(node: Node) -> void:
	if _skinned.erase(node.get_instance_id()) and node is MeshInstance3D:
		_remove_skin_overlay(node as MeshInstance3D)

func _apply_new_skin(id: int) -> void:
	if not sss_on or not is_instance_id_valid(id):
		return
	var mesh := instance_from_id(id) as MeshInstance3D
	var scene := get_tree().current_scene
	if mesh and scene is Node3D and scene.is_ancestor_of(mesh):
		_style_skin(mesh)

func _apply_sss(scene: Node) -> void:
	if not sss_on:
		_clear_sss()
		return
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		_style_skin(node as MeshInstance3D)

func _style_skin(mesh: MeshInstance3D) -> void:
	if not mesh or not mesh.mesh or not _looks_like_skin(mesh) or mesh.material_overlay != null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SssShader
	mat.set_shader_parameter("strength", 0.78 if quality == 0 else 1.0)
	_bind_albedo(mesh, mat)
	mesh.material_overlay = mat
	_skinned[mesh.get_instance_id()] = weakref(mesh)

func _bind_albedo(mesh: MeshInstance3D, mat: ShaderMaterial) -> void:
	var source: Material = mesh.material_override
	if source == null and mesh.mesh and mesh.mesh.get_surface_count() > 0:
		source = mesh.get_active_material(0)
	if source is BaseMaterial3D:
		var base := source as BaseMaterial3D
		mat.set_shader_parameter("albedo_fallback", Vector3(base.albedo_color.r, base.albedo_color.g, base.albedo_color.b))
		if base.albedo_texture:
			mat.set_shader_parameter("albedo_tex", base.albedo_texture)
			mat.set_shader_parameter("use_albedo_tex", true)
			return
	mat.set_shader_parameter("use_albedo_tex", false)

func _looks_like_skin(mesh: MeshInstance3D) -> bool:
	if _is_under_named(mesh, ["Grip", "PackWeapon", "Weapon", "AtmosphereFx"]):
		return false
	var label := String(mesh.name).to_lower()
	if label.contains("cloth") or label.contains("shirt") or label.contains("pant") or label.contains("weapon") or label.contains("gun"):
		return false
	var character := _is_under_named(mesh, ["Operator", "WalkerWeightedVisual", "CharacterSkeleton", "AngeloCharacter"])
	if not character:
		return false
	if _is_under_named(mesh, ["Operator"]) and _is_under_named(mesh, ["Skeleton3D"]):
		return true
	var mat: Material = mesh.material_override
	if mat == null and mesh.mesh and mesh.mesh.get_surface_count() > 0:
		mat = mesh.get_active_material(0)
	if mat:
		var mat_name := String(mat.resource_name).to_lower()
		if mat_name.contains("zombie") or mat_name.contains("skin"):
			return true
	if mat is BaseMaterial3D:
		var tex := (mat as BaseMaterial3D).albedo_texture
		if tex:
			var path := (String(tex.resource_path) + " " + String(tex.resource_name)).to_lower()
			if path.contains("skin") or path.contains("zombie1color"):
				return true
		elif mat is StandardMaterial3D:
			var c := (mat as StandardMaterial3D).albedo_color
			var human := c.r > 0.72 and c.g > 0.45 and c.g < 0.78 and c.b > 0.28 and c.b < 0.62 and c.r > c.g
			var zombie := c.g > 0.55 and c.r > 0.35 and c.r < 0.65 and c.b < 0.42 and c.g > c.r
			return human or zombie
	return label.contains("skin")

func _is_under_named(node: Node, names: Array) -> bool:
	var cursor := node
	while cursor:
		var label := String(cursor.name)
		for item in names:
			if label.contains(str(item)):
				return true
		cursor = cursor.get_parent()
	return false

func _build_reflection(scene: Node) -> void:
	var wet := _find_wet(scene)
	if wet == null:
		return
	_wet_y = wet.global_position.y
	_reflect_mat = ShaderMaterial.new()
	_reflect_mat.shader = ReflectShader
	_reflect_mat.set_shader_parameter("strength", 0.38 if quality == 0 else 0.62)
	_reflect_mat.set_shader_parameter("use_planar", quality == 1)
	_sheet = SourceBoundEffect.new()
	_sheet.name = "WetPlanarSheet"
	var plane := PlaneMesh.new()
	var size := Vector2(18, 16)
	if wet.mesh is PlaneMesh:
		size = (wet.mesh as PlaneMesh).size
	plane.size = size
	_sheet.mesh = plane
	_sheet.material_override = _reflect_mat
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.layers = 1 << (REFLECT_LAYER - 1)
	_root.add_child(_sheet)
	_sheet.global_transform = wet.global_transform
	_sheet.global_position.y += 0.025
	(_sheet as SourceBoundEffect).follow(wet)
	var main_cam := get_viewport().get_camera_3d()
	if main_cam:
		main_cam.cull_mask |= _sheet.layers
	if quality == 1:
		_viewport = SubViewport.new()
		_viewport.name = "PlanarViewport"
		_viewport.size = Vector2i(320, 180)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_viewport.own_world_3d = false
		_viewport.transparent_bg = false
		_root.add_child(_viewport)
		_viewport.world_3d = get_viewport().world_3d
		_mirror = Camera3D.new()
		_mirror.name = "PlanarCamera"
		_mirror.cull_mask = 0xFFFFF & ~_sheet.layers
		_viewport.add_child(_mirror)
		_reflect_mat.set_shader_parameter("reflect_tex", _viewport.get_texture())

func _update_mirror() -> void:
	if _mirror == null or _viewport == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	cam.cull_mask |= 1 << (REFLECT_LAYER - 1)
	_mirror.fov = cam.fov
	_mirror.near = cam.near
	_mirror.far = cam.far
	var reflected := cam.global_transform
	reflected.origin.y = 2.0 * _wet_y - reflected.origin.y
	reflected.basis.y = -reflected.basis.y
	reflected.basis.z = -reflected.basis.z
	_mirror.global_transform = reflected
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if Engine.get_frames_drawn() % 2 == 0 else SubViewport.UPDATE_DISABLED

func _build_caustics(scene: Node) -> void:
	if _root == null:
		return
	var holder := _root.get_node_or_null("Caustics") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Caustics"
		_root.add_child(holder)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh == _sheet or not _looks_like_water(mesh):
			continue
		if _has_caustic_for(holder, mesh):
			continue
		var overlay := SourceBoundEffect.new()
		overlay.name = "CausticOverlay"
		overlay.mesh = mesh.mesh
		var mat := ShaderMaterial.new()
		mat.shader = CausticShader
		mat.set_shader_parameter("strength", 0.55 if quality == 0 else 0.9)
		overlay.material_override = mat
		overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		overlay.set_meta("source_id", mesh.get_instance_id())
		holder.add_child(overlay)
		overlay.global_transform = mesh.global_transform
		overlay.global_position.y += 0.05
		overlay.follow(mesh)

func _has_caustic_for(holder: Node3D, mesh: MeshInstance3D) -> bool:
	var source_id := mesh.get_instance_id()
	for child in holder.get_children():
		if int(child.get_meta("source_id", 0)) == source_id:
			return true
	return false

func _looks_like_water(mesh: MeshInstance3D) -> bool:
	if mesh.name == "CausticOverlay" or mesh.name == "WetPlanarSheet":
		return false
	var label := String(mesh.name).to_lower()
	if label.contains("sheen") or label.contains("wet") or label.contains("asphalt"):
		return false
	if label.contains("water") or label.contains("river"):
		return true
	var under_river := _is_under_named(mesh, ["DayRiverfront", "River"])
	var mat: Material = mesh.material_override
	if mat == null and mesh.mesh and mesh.mesh.get_surface_count() > 0:
		mat = mesh.get_active_material(0)
	if mat is StandardMaterial3D and mesh.mesh is BoxMesh:
		var c := (mat as StandardMaterial3D).albedo_color
		var size := (mesh.mesh as BoxMesh).size
		var teal := c.r < 0.20 and c.g > 0.22 and c.g < 0.46 and c.b > 0.32 and c.b < 0.62 and c.b + 0.04 >= c.g
		var wide := size.x > 8.0 and size.z > 8.0 and size.y < 0.5
		return wide and (teal or under_river)
	return under_river and mesh.mesh is PlaneMesh

func _build_extra_wet(scene: Node) -> void:
	if _root == null or _reflect_mat == null:
		return
	for node in scene.find_children("*Wet*", "MeshInstance3D", true, false):
		var wet := node as MeshInstance3D
		if wet == null or wet == _sheet or String(wet.name).contains("Planar") or _is_under_named(wet, ["AtmosphereFx"]):
			continue
		var already := false
		for child in _root.get_children():
			if str(child.get_meta("wet_source", "")) == str(wet.get_path()):
				already = true
				break
		if already:
			continue
		var sheet := SourceBoundEffect.new()
		sheet.name = "WetPlanarSheetExtra"
		var plane := PlaneMesh.new()
		plane.size = (wet.mesh as PlaneMesh).size if wet.mesh is PlaneMesh else Vector2(8, 16)
		sheet.mesh = plane
		sheet.material_override = _reflect_mat
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.layers = 1 << (REFLECT_LAYER - 1)
		sheet.set_meta("wet_source", str(wet.get_path()))
		_root.add_child(sheet)
		sheet.global_transform = wet.global_transform
		sheet.global_position.y += 0.025
		sheet.follow(wet)

func _build_shafts(scene: Node) -> void:
	if _root == null:
		return
	var holder := _root.get_node_or_null("FogShafts") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "FogShafts"
		_root.add_child(holder)
	var limit := 6 if quality == 0 else 12
	var made := holder.get_child_count()
	for node in scene.find_children("*", "Light3D", true, false):
		if made >= limit:
			break
		var light := node as Light3D
		if light == null or not light.visible or light.light_energy < 0.4:
			continue
		if light is DirectionalLight3D:
			continue
		var already := false
		for child in holder.get_children():
			if int(child.get_meta("light_id", 0)) == light.get_instance_id():
				already = true
				break
		if already:
			continue
		var shaft := SourceBoundEffect.new()
		shaft.set_meta("light_id", light.get_instance_id())
		var cone := CylinderMesh.new()
		cone.top_radius = 0.06
		cone.bottom_radius = 0.95 if quality == 0 else 1.35
		cone.height = 3.6 if quality == 0 else 5.2
		cone.radial_segments = 10
		shaft.mesh = cone
		var mat := ShaderMaterial.new()
		mat.shader = ShaftShader
		mat.set_shader_parameter("shaft_color", light.light_color)
		mat.set_shader_parameter("strength", 0.28 if quality == 0 else 0.46)
		shaft.material_override = mat
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(shaft)
		_place_shaft(shaft, light, cone.height)
		shaft.follow(light)
		made += 1

func _place_shaft(shaft: MeshInstance3D, light: Light3D, height: float) -> void:
	if light is SpotLight3D:
		var aim := -light.global_transform.basis.z.normalized()
		shaft.global_position = light.global_position + aim * (height * 0.48)
		if absf(aim.dot(Vector3.UP)) < 0.98:
			shaft.look_at(shaft.global_position + aim, Vector3.UP)
			shaft.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		return
	shaft.global_position = light.global_position + Vector3(0, -height * 0.42, 0)

func _find_wet(scene: Node) -> MeshInstance3D:
	for path in ["StreetWetLook/WetAsphaltHighlights", "OpenWorldNorth/NorthWetStreet"]:
		var node := scene.get_node_or_null(path)
		if node is MeshInstance3D:
			return node
	for node in scene.find_children("*Wet*", "MeshInstance3D", true, false):
		if _is_under_named(node, ["AtmosphereFx"]) or String(node.name).contains("Planar"):
			continue
		return node as MeshInstance3D
	return null

func _load() -> void:
	var file := ConfigFile.new()
	if file.load(CONFIG) != OK:
		return
	sss_on = bool(file.get_value("fx", "sss", true))
	reflect_on = bool(file.get_value("fx", "reflect", true))
	caustics_on = bool(file.get_value("fx", "caustics", true))
	fog_on = bool(file.get_value("fx", "fog", true))
	quality = int(file.get_value("fx", "quality", 0))

func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("fx", "sss", sss_on)
	file.set_value("fx", "reflect", reflect_on)
	file.set_value("fx", "caustics", caustics_on)
	file.set_value("fx", "fog", fog_on)
	file.set_value("fx", "quality", quality)
	file.save(CONFIG)
