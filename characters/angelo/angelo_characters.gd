extends RefCounted
## Angelo's 5 characters (Blender, 36 bones each). Same GLB in lobby and match.
## Selection persists in user://wardrobe.cfg [character] id; co-op exchanges the id.
const IDS: Array[String] = ["tactical", "rescue", "police", "medic", "military"]
## Angelo requested the existing Codex Operator as the playable character.
## Keep the legacy assets/addressable IDs for rollback; only Operator looks are selectable.
const OPERATOR_IDS: Array[String] = ["operator_sand", "operator_black",
	"operator_gray", "operator_olive", "operator_street"]
const DEFAULT_ID := "operator_sand"
const PLAYABLE_IDS: Array[String] = OPERATOR_IDS
const ALL_IDS: Array[String] = ["tactical", "rescue", "police", "medic",
	"military", "operator_sand", "operator_black", "operator_gray",
	"operator_olive", "operator_street"]
const NAMES := {"tactical": "Tactical", "rescue": "Orange Rescue", "police": "Police",
	"medic": "Medic", "military": "Military Tanks",
	"operator_sand": "Op Sand", "operator_black": "Op Black",
	"operator_gray": "Op Gray", "operator_olive": "Op Olive",
	"operator_street": "Op Street"}
const BONE_COUNT := 36
const TARGET_HEIGHT := 1.63
## Native GLB AABB heights (measured from POSITION accessor min/max).
## Angelo order 2026-12-22: every playable character exactly 1.63 m,
## same in lobby and gameplay; same height as zombie10 at 1.63 m.
const NATIVE_HEIGHTS := {"tactical": 1.685, "rescue": 1.655, "police": 1.685,
	"medic": 1.665, "military": 1.755, "operator_sand": 1.63,
	"operator_black": 1.63, "operator_gray": 1.63, "operator_olive": 1.63,
	"operator_street": 1.63}
const ANIMS: Array[String] = ["idle", "walk", "run", "strafe", "dash", "shoot", "reload", "flinch"]
const OPERATOR_LOOPS: Array[String] = ["idle", "lobby_idle", "aim_idle",
	"walk_forward", "run_forward", "strafe_left", "strafe_right", "downed_idle"]

static func is_operator(id: String) -> bool:
	return OPERATOR_IDS.has(id)

static func scale_for(id: String) -> float:
	var clean := id if ALL_IDS.has(id) else DEFAULT_ID
	return TARGET_HEIGHT / float(NATIVE_HEIGHTS[clean])

static func path_for(id: String) -> String:
	if not ALL_IDS.has(id):
		id = DEFAULT_ID
	if is_operator(id):
		return "res://characters/operator/%s.glb" % id
	return "res://characters/angelo/%s.glb" % (id if IDS.has(id) else IDS[0])

static func selected_id() -> String:
	var cfg := ConfigFile.new()
	if cfg.load("user://wardrobe.cfg") == OK:
		var saved := String(cfg.get_value("character", "id", DEFAULT_ID))
		if PLAYABLE_IDS.has(saved):
			return saved
		# Migrate an old/invalid character without touching other wardrobe keys.
		cfg.set_value("character", "id", DEFAULT_ID)
		cfg.save("user://wardrobe.cfg")
	return DEFAULT_ID

static func select(id: String) -> String:
	var clean := id if PLAYABLE_IDS.has(id) else DEFAULT_ID
	var cfg := ConfigFile.new()
	cfg.load("user://wardrobe.cfg")
	cfg.set_value("character", "id", clean)
	cfg.save("user://wardrobe.cfg")
	return clean

## Spawn one character instance. Returns root Node3D with meta character_id,
## skeleton (36 bones) and AnimationPlayer, or null if the GLB is missing.
static func spawn(id: String) -> Node3D:
	if not ALL_IDS.has(id):
		id = DEFAULT_ID
	var packed := load(path_for(id)) as PackedScene
	var root: Node3D = null
	if packed != null:
		root = packed.instantiate() as Node3D
	if root == null:
		# Fresh clone / missing .godot import cache made load() fail and
		# the game silently fell back to the blocky procedural body
		# (Angelo 2026-12-23). Parse the raw GLB directly instead:
		# Operator must appear identical in lobby and campaign, always.
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path_for(id), state) == OK:
			root = doc.generate_scene(state) as Node3D
	if root == null:
		return null
	root.name = "AngeloCharacter"
	root.set_meta("character_id", id)
	# Uniform scale to exactly 1.63 m. GLB feet sit at y=-0.005 native,
	# so lift by that amount scaled: feet land on y=0, no sink/float.
	var s := scale_for(id)
	root.scale = Vector3.ONE * s
	root.position.y = 0.0 if is_operator(id) else 0.005 * s
	root.set_meta("target_height", TARGET_HEIGHT)
	if is_operator(id):
		# The five palettes are linear COLOR_0 values. Some Godot importers
		# leave vertex albedo disabled for the GLB's shared Woven material.
		for part in root.find_children("*","MeshInstance3D",true,false):
			var source = part.get_active_material(0)
			if source is StandardMaterial3D and not source.vertex_color_use_as_albedo:
				var palette = source.duplicate()
				palette.vertex_color_use_as_albedo = true
				part.material_override = palette
	var anim := _find_anim(root)
	if anim != null:
		for a in anim.get_animation_list():
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["idle", "walk", "run", "strafe"] or OPERATOR_LOOPS.has(a) else Animation.LOOP_NONE
		play(root, "idle")
	return root

static func skeleton_of(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := skeleton_of(child)
		if found != null:
			return found
	return null

static func _find_anim(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_anim(child)
		if found != null:
			return found
	return null

static func play(root: Node, anim_name: String, blend := 0.12, speed_scale := 1.0) -> bool:
	var anim := _find_anim(root)
	if anim == null or not anim.has_animation(anim_name):
		return false
	if anim.current_animation != anim_name:
		anim.play(anim_name, blend, speed_scale)
	return true

## Drive locomotion from gameplay state; legs keep moving while shooting.
static func drive(root: Node, speed: float, strafing: bool, dashing: bool,
		shooting: bool, reloading: bool, flinching: bool) -> String:
	var want := "idle"
	if flinching:
		want = "flinch"
	elif dashing:
		want = "dash"
	elif reloading and speed <= 0.4:
		want = "reload"
	elif shooting and speed <= 0.4:
		want = "shoot"
	elif strafing and speed > 0.4:
		want = "strafe"
	elif speed > 3.2:
		want = "run"
	elif speed > 0.4:
		want = "walk"
	if is_operator(String(root.get_meta("character_id", ""))):
		# Operator clip names; reload_pistol is 0.32 s, same as game pose.
		# Flinch plays faster/stronger (Angelo QA: flinch was weak).
		var op := {"idle": "aim_idle", "flinch": "flinch_back", "dash": "run_forward",
			"reload": "reload_pistol", "shoot": "shoot_pistol",
			"strafe": "strafe_right", "run": "run_forward", "walk": "walk_forward"}
		want = String(op[want])
		play(root, want, 0.08, 1.45 if want == "flinch_back" else 1.0)
		return want
	play(root, want)
	return want
