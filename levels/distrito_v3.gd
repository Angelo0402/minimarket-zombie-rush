extends Node3D
## Distrito Minimarket v3 (Bob, Angelo aprobo 2026-12-24) PRUEBA.
## 100x100 m detailed district centered on the minimarket (origin).
## LOD: visibility_range by category + interior meshes (int_*) only
## visible when the player is inside/near the minimarket block.
## Collisions: AABBs derived from building geometry appended to the
## host map_boxes registry (same registry player/zombies/projectiles use).
## Gameplay spots (doors/boards/box/wall-buy/perks) are staged markers;
## existing campaign systems keep owning prices/sync (Dot lanes intact).

const MODEL := preload("res://art/props/distrito_minimarket_v3.glb")
const Colliders := preload("res://levels/distrito_v3_colliders.gd")
const MatShader := preload("res://levels/distrito_materials.gdshader")
const Self := preload("res://levels/distrito_v3.gd")
const OFFSET := Vector3(0, 0, 55)

# Staged gameplay spots in district space (visual anchors already in GLB).
const SPOTS := {
	"mystery_box": Vector3(0, 0, -14),
	"perk_verde": Vector3(-16, 0, 0),
	"perk_roja": Vector3(16, 0, 0),
	"perk_azul": Vector3(0, 0, 16),
	"door_750": Vector3(-24, 0, -24),
	"door_1000": Vector3(24, 0, -24),
	"door_1250": Vector3(-24, 0, 24),
	"door_1500": Vector3(24, 0, 24),
}
# Boarded-window zombie spawn anchors (outside looking in).
const BOARD_SPAWNS: Array[Vector3] = [
	Vector3(-10, 0, -12), Vector3(10, 0, -12),
	Vector3(-12, 0, 10), Vector3(12, 0, 10),
	Vector3(0, 0, -18), Vector3(-18, 0, 0), Vector3(18, 0, 0),
]

var _interior: Array[MeshInstance3D] = []
var _host: Node
var _timer := 0.0
var interior_visible := true

static func spawn(parent: Node) -> Node3D:
	if parent.has_node("DistritoV3PRUEBA"):
		return parent.get_node("DistritoV3PRUEBA")
	var node: Node3D = Self.new()
	node.name = "DistritoV3PRUEBA"
	node._host = parent
	parent.add_child(node)
	node.position = OFFSET
	var model: Node3D = MODEL.instantiate()
	model.name = "DistritoModel"
	node.add_child(model)
	node._apply_lod(model)
	node._apply_materials(model)
	node._register_colliders(parent)
	node._stage_spots()
	return node

func _apply_lod(model: Node) -> void:
	for child in model.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.name.begins_with("int__"):
				_interior.append(mi)
				mi.visibility_range_end = 34.0
				mi.visibility_range_end_margin = 4.0
			elif mi.name.contains("signo_") or mi.name.contains("neon_") or mi.name.contains("edificios_"):
				mi.visibility_range_end = 130.0
				mi.visibility_range_end_margin = 8.0
			elif mi.name.contains("asfalto") or mi.name.contains("aceras"):
				mi.visibility_range_end = 150.0
				mi.visibility_range_end_margin = 8.0
			else:
				mi.visibility_range_end = 60.0
				mi.visibility_range_end_margin = 6.0
			# Distance culling uses the AABB center. A single mesh batches props
			# across multiple streets; retain it until the nearest edge is distant.
			mi.visibility_range_end += (mi.global_transform.basis * mi.get_aabb().size).length() * 0.5

# Muse 01-04 materials PRUEBA. Profiles: Performance/Balanced/Quality
# (settings.cfg graphics/profile, default balanced; --gfx=<name> override).
# Skips emissive signo/neon (Dot 11 bloom lane). Approximations labeled in shader.
static func gfx_profile() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gfx="):
			return a.trim_prefix("--gfx=").to_lower()
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		# Settings menu writes graphics/visual_profile. Keep the older
		# graphics/profile key as a fallback so 01-04 follow the same tier.
		if cfg.has_section_key("graphics", "visual_profile"):
			return str(cfg.get_value("graphics", "visual_profile", "balanced")).to_lower()
		return str(cfg.get_value("graphics", "profile", "balanced")).to_lower()
	return "balanced"

func _apply_materials(model: Node) -> void:
	var profile := gfx_profile()
	var quality := 0.0 if profile == "performance" else (2.0 if profile == "quality" else 1.0)
	var applied := 0
	for child in model.find_children("*", "MeshInstance3D", true, false):
		if not (child is MeshInstance3D):
			continue
		var mi := child as MeshInstance3D
		var n := mi.name.to_lower()
		if n.contains("signo_") or n.contains("neon_") or n.contains("luz"):
			continue
		# category: [noise_scale, roughness, metallic, ao]
		var cat := [1.4, 0.85, 0.0, 0.35]
		if n.contains("asfalto"):
			cat = [2.2, 0.62, 0.0, 0.30] # wet asphalt smoother patches
		elif n.contains("aceras") or n.contains("concreto"):
			cat = [1.8, 0.92, 0.0, 0.38]
		elif n.contains("vidrio") or n.contains("cristal"):
			cat = [0.6, 0.18, 0.1, 0.10]
		elif n.contains("metal") or n.contains("poste") or n.contains("reja"):
			cat = [1.0, 0.42, 0.65, 0.28]
		elif n.begins_with("int__"):
			cat = [1.1, 0.80, 0.0, 0.30]
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			var mat := ShaderMaterial.new()
			mat.shader = MatShader
			var base := Color(0.5, 0.5, 0.5)
			if src is StandardMaterial3D:
				base = (src as StandardMaterial3D).albedo_color
			mat.set_shader_parameter("base_color", base)
			mat.set_shader_parameter("noise_scale", cat[0])
			mat.set_shader_parameter("roughness_base", cat[1])
			mat.set_shader_parameter("metallic_base", cat[2])
			mat.set_shader_parameter("ao_strength", cat[3] if quality > 0.0 else cat[3] * 0.5)
			mat.set_shader_parameter("normal_strength", 0.0 if quality == 0.0 else 0.35)
			mat.set_shader_parameter("quality", quality)
			if src is StandardMaterial3D and (src as StandardMaterial3D).emission_enabled:
				mat.set_shader_parameter("emission_color", (src as StandardMaterial3D).emission)
				mat.set_shader_parameter("emission_energy", (src as StandardMaterial3D).emission_energy_multiplier)
			mi.set_surface_override_material(s, mat)
			applied += 1
	print("VISUAL12 materials applied=", applied, " profile=", profile)

func _register_colliders(parent: Node) -> void:
	if not ("map_boxes" in parent):
		return
	for b in Colliders.BOXES:
		var aabb := AABB(Vector3(b[0], 0.0, b[1]) + OFFSET, Vector3(b[2], 3.2, b[3]))
		if not parent.map_boxes.has(aabb):
			parent.map_boxes.append(aabb)

func _stage_spots() -> void:
	for key in SPOTS:
		var marker := Marker3D.new()
		marker.name = "Spot_" + key
		marker.position = SPOTS[key]
		add_child(marker)
	for i in BOARD_SPAWNS.size():
		var marker := Marker3D.new()
		marker.name = "BoardSpawn_%d" % i
		marker.position = BOARD_SPAWNS[i]
		add_child(marker)

func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	var near := true
	if _host and "player" in _host and _host.player:
		var p: Vector3 = _host.player.global_position
		# Stay loaded in a guard band instead of alternating at an edge.
		var pad := 6.0 if interior_visible else 0.0
		near = absf(p.x) < 26.0 + pad and p.z > OFFSET.z - 26.0 - pad and p.z < OFFSET.z + 30.0 + pad
	if near != interior_visible:
		interior_visible = near
		for mi in _interior:
			mi.visible = near
