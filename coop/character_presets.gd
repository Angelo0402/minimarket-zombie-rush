extends RefCounted
## Angelo 2026-12-20: every character gets at least 5 clothing/color presets.
## IDs only travel over the network (coop_session validates character+preset);
## this file is the single art source for what those IDs look like, in the
## lobby and in the match. Same skeleton/stats for every preset.
const CHARACTERS: Array[String] = ["hero_a", "hero_b", "hero_c", "hero_d"]
const NAMES := {
	"hero_a": "MARCO", "hero_b": "LUCIA", "hero_c": "DRE", "hero_d": "SOFIA",
}
# preset: [label, shirt, pants, shoes, hair, skin]
const PRESETS := {
	"hero_a": [
		["Night Clerk", "#315bb4", "#263555", "#e8e4da", "#2b1c14", "#c98a5e"],
		["Neon Runner", "#12b5a5", "#14202e", "#ffd23f", "#101418", "#c98a5e"],
		["Orange Shift", "#ea8c48", "#3a2c22", "#292130", "#542c21", "#c98a5e"],
		["Red Jacket", "#c2273a", "#1d2436", "#f2f2f2", "#1a120c", "#c98a5e"],
		["Gold Chain", "#f2b63c", "#24304a", "#12b5a5", "#3a2417", "#c98a5e"],
	],
	"hero_b": [
		["Teal Hoodie", "#0e7c86", "#22283d", "#ffffff", "#241611", "#e0a878"],
		["Pink Pop", "#e75480", "#2e2440", "#ffd23f", "#3a1f2e", "#e0a878"],
		["Cyan Street", "#22c3d6", "#182236", "#e75480", "#101418", "#e0a878"],
		["Cream Knit", "#ead9b0", "#6b4a35", "#8a5a3b", "#5a3a22", "#e0a878"],
		["Violet Night", "#6c4bd8", "#1c1c30", "#22c3d6", "#2a1a4a", "#e0a878"],
	],
	"hero_c": [
		["Green Work", "#3f7d4e", "#2c2c34", "#c98a4b", "#0e0e12", "#8a5a3b"],
		["Blue Denim", "#2b4c9b", "#33507e", "#e8e4da", "#14100c", "#8a5a3b"],
		["Yellow Rain", "#f2c230", "#24304a", "#292130", "#0e0e12", "#8a5a3b"],
		["Black Ops", "#22242c", "#17181f", "#3a3f4a", "#0e0e12", "#8a5a3b"],
		["Coral Wave", "#ff7a59", "#1f3a4d", "#ffffff", "#241611", "#8a5a3b"],
	],
	"hero_d": [
		["White Tee", "#f0ead8", "#315bb4", "#e75480", "#6b3a22", "#f2c49b"],
		["Mint Fresh", "#7fe0c3", "#24404a", "#ffffff", "#3a2417", "#f2c49b"],
		["Sunset", "#ff8c42", "#5a2c4a", "#ffd23f", "#7a3a1e", "#f2c49b"],
		["Navy Pro", "#1f3350", "#141c2c", "#22c3d6", "#2b1c14", "#f2c49b"],
		["Lilac Dream", "#b79ced", "#3a2c5a", "#ffffff", "#4a2c6b", "#f2c49b"],
	],
}
const AVATAR_SCALE := 0.78 # Angelo: character pequeno, lobby and match share this.
const LOOK_PATH := "user://coop_look.cfg" # single persistence source: lobby writes, lobby+match read

static func valid(character: String, preset: int) -> bool:
	return PRESETS.has(character) and preset >= 0 and preset < PRESETS[character].size()

## Persist the chosen look. Invalid IDs never touch the saved file.
static func save_look(character: String, preset: int) -> Error:
	if not valid(character, preset):
		return ERR_INVALID_PARAMETER
	var cfg := ConfigFile.new()
	cfg.set_value("look", "character", character)
	cfg.set_value("look", "preset", preset)
	return cfg.save(LOOK_PATH)

## {} when nothing valid is saved (solo default look stays untouched).
static func load_look() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(LOOK_PATH) != OK:
		return {}
	var character := String(cfg.get_value("look", "character", ""))
	var preset := int(cfg.get_value("look", "preset", -1))
	if not valid(character, preset):
		return {}
	return {"character": character, "preset": preset}

static func preset_data(character: String, preset: int) -> Array:
	if not valid(character, preset):
		return PRESETS["hero_a"][0]
	return PRESETS[character][preset]

static func _mat(hex: String, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.72
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(hex)
		m.emission_energy_multiplier = glow
	return m

static func _box(parent: Node3D, pos: Vector3, size: Vector3, hex: String, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(hex, glow)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Builds a lobby avatar with the SAME joint names as main.character(), so
## character_skeleton.gd (15 bones: pelvis/spine/head/arms+forearm+hand/
## legs+shin+foot) poses it. Pose first, animate from the pose.
static func build_avatar(character: String, preset: int) -> Node3D:
	var p: Array = preset_data(character, preset)
	var actor := Node3D.new()
	actor.name = "Avatar_" + character
	actor.scale = Vector3.ONE * AVATAR_SCALE
	actor.set_meta("character", character)
	actor.set_meta("preset", preset)
	var body := Node3D.new()
	body.name = "Body"
	actor.add_child(body)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.30, 0)
	body.add_child(head)
	_box(head, Vector3(0, 0.12, 0), Vector3(0.52, 0.48, 0.46), p[5]) # face
	_box(head, Vector3(0, 0.40, 0.02), Vector3(0.54, 0.16, 0.48), p[4]) # hair
	_box(head, Vector3(0, 0.24, -0.20), Vector3(0.54, 0.30, 0.10), p[4]) # hair back
	for x in [-0.12, 0.12]:
		_box(head, Vector3(x, 0.16, 0.24), Vector3(0.08, 0.09, 0.03), "#1c1c22") # eyes
	_box(head, Vector3(0, -0.02, 0.24), Vector3(0.16, 0.04, 0.03), "#8a4a42") # mouth
	_box(body, Vector3(0, 0.92, 0), Vector3(0.58, 0.58, 0.34), p[1]) # shirt
	_box(body, Vector3(0, 1.18, 0), Vector3(0.60, 0.10, 0.36), p[3], 0.25) # collar accent
	_box(body, Vector3(0, 0.66, 0), Vector3(0.56, 0.12, 0.34), p[2]) # belt/waist
	var arms: Array[Node3D] = []
	for side in [-1, 1]:
		var sfx := "L" if side == -1 else "R"
		var arm := Node3D.new()
		arm.name = "Arm" + sfx
		arm.position = Vector3(float(side) * 0.40, 1.12, 0)
		body.add_child(arm)
		arms.append(arm)
		_box(arm, Vector3(0, -0.10, 0), Vector3(0.19, 0.24, 0.22), p[1]) # sleeve
		var fore := Node3D.new()
		fore.name = "Forearm" + sfx
		fore.position = Vector3(0, -0.24, 0)
		arm.add_child(fore)
		_box(fore, Vector3(0, -0.10, 0), Vector3(0.16, 0.24, 0.18), p[5])
		var hand := Node3D.new()
		hand.name = "Hand" + sfx
		hand.position = Vector3(0, -0.24, 0)
		fore.add_child(hand)
		_box(hand, Vector3(0, -0.05, 0), Vector3(0.17, 0.14, 0.18), p[5])
		var leg := Node3D.new()
		leg.name = "Leg" + sfx
		leg.position = Vector3(float(side) * 0.16, 0.62, 0)
		actor.add_child(leg)
		_box(leg, Vector3(0, -0.14, 0), Vector3(0.24, 0.30, 0.27), p[2]) # thigh
		var shin := Node3D.new()
		shin.name = "Shin" + sfx
		shin.position = Vector3(0, -0.29, 0)
		leg.add_child(shin)
		_box(shin, Vector3(0, -0.11, 0), Vector3(0.22, 0.24, 0.25), p[2])
		var foot := Node3D.new()
		foot.name = "Foot" + sfx
		foot.position = Vector3(0, -0.26, 0)
		shin.add_child(foot)
		_box(foot, Vector3(0, 0.03, 0.05), Vector3(0.26, 0.13, 0.36), p[3], 0.12) # sneaker
	preload("res://character_skeleton.gd").attach_to(actor, body, head, arms[0], arms[1])
	return actor

## Idle/ready pose animation from the skeleton joints: breathing, sway,
## arm swing; Ready = arms up, bounce. Never a statue.
## Joint nodes cached in actor meta on first pose: lobby _process poses up
## to 5 avatars/frame; 13 get_node_or_null path lookups each was pure waste
## once the avatar is built. Cache order: body, head, arm/fore/hand/leg/
## shin/foot L then R. Invalid/missing entries rebuild the cache.
static func _pose_joints(actor: Node3D) -> Array:
	var cached: Array = actor.get_meta("pose_joints", [])
	if cached.size() == 14:
		var ok := true
		for j in cached:
			if j != null and not is_instance_valid(j):
				ok = false
				break
		if ok and cached[0] != null:
			return cached
	var body := actor.get_node_or_null("Body") as Node3D
	if body == null:
		return []
	var joints: Array = [body, body.get_node_or_null("Head")]
	for sfx in ["L", "R"]:
		joints.append(body.get_node_or_null("Arm" + sfx))
		joints.append(body.get_node_or_null("Arm" + sfx + "/Forearm" + sfx))
		joints.append(body.get_node_or_null("Arm" + sfx + "/Forearm" + sfx + "/Hand" + sfx))
		joints.append(actor.get_node_or_null("Leg" + sfx))
		joints.append(actor.get_node_or_null("Leg" + sfx + "/Shin" + sfx))
		joints.append(actor.get_node_or_null("Leg" + sfx + "/Shin" + sfx + "/Foot" + sfx))
	actor.set_meta("pose_joints", joints)
	return joints

static func pose(actor: Node3D, t: float, ready: bool) -> void:
	var joints := _pose_joints(actor)
	if joints.is_empty():
		return
	var body := joints[0] as Node3D
	var phase := float(actor.get_meta("pose_phase", 0.0))
	var breathe := sin(t * 2.1 + phase)
	body.position.y = 0.012 * breathe + (0.05 * absf(sin(t * 5.0 + phase)) if ready else 0.0)
	body.rotation.z = 0.03 * sin(t * 1.4 + phase)
	body.rotation.y = 0.10 * sin(t * 0.7 + phase)
	var head := joints[1] as Node3D
	if head:
		head.rotation.y = 0.16 * sin(t * 0.55 + phase * 1.7)
		head.rotation.z = 0.04 * sin(t * 0.9 + phase)
	for side in 2:
		var dir := 1.0 if side == 0 else -1.0
		var base := 2 + side * 6
		var arm := joints[base] as Node3D
		if arm:
			if ready:
				arm.rotation.z = dir * -2.55 + 0.18 * sin(t * 6.0 + phase) * dir
				arm.rotation.x = 0.15 * sin(t * 6.0 + phase)
			else:
				arm.rotation.z = dir * 0.10 + 0.05 * breathe * dir
				arm.rotation.x = 0.14 * sin(t * 1.8 + phase) * dir
		var fore := joints[base + 1] as Node3D
		if fore:
			fore.rotation.x = -0.35 - 0.10 * sin(t * 1.8 + phase) * dir if not ready else -0.25 + 0.20 * sin(t * 6.0 + phase) * dir
		var hand := joints[base + 2] as Node3D
		if hand:
			# Pose -> anim: wrists wave when ready, sway loose when idle.
			hand.rotation.z = (0.45 * sin(t * 6.0 + phase) * dir) if ready else (0.08 * sin(t * 1.8 + phase) * dir)
			hand.rotation.x = -0.10 * sin(t * 2.1 + phase) * dir
		var leg := joints[base + 3] as Node3D
		if leg:
			leg.rotation.x = 0.05 * sin(t * 1.4 + phase) * dir
		var shin := joints[base + 4] as Node3D
		if shin:
			# Ready bounce bends both knees; idle keeps a small weight shift.
			shin.rotation.x = (0.22 + 0.18 * absf(sin(t * 5.0 + phase))) if ready else (0.06 + 0.04 * sin(t * 1.4 + phase + PI) * dir)
		var foot := joints[base + 5] as Node3D
		if foot:
			# Ankles counter the knee so feet stay planted; idle toe-tap alternates.
			foot.rotation.x = (-0.18 - 0.14 * absf(sin(t * 5.0 + phase))) if ready else (0.07 * maxf(0.0, sin(t * 2.8 + phase)) * dir)
