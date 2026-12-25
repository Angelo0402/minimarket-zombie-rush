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
	"walk_forward", "run_forward", "strafe_left", "strafe_right", "downed_idle",
	"walk_strafe_left", "walk_strafe_right", "run_strafe_left", "run_strafe_right",
	"strafe_run_left", "strafe_run_right", "strafe_sprint_left", "strafe_sprint_right",
	"walk_backward", "run_backward", "backpedal_run"]
const LOCO_LIBRARY := "res://characters/operator/operator_loco_clips.res"
const TURN_THRESHOLD := 0.52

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
		if is_operator(id):
			_merge_loco_clips(anim)
		for a in anim.get_animation_list():
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["idle", "walk", "run", "strafe"] or OPERATOR_LOOPS.has(a) else Animation.LOOP_NONE
		play(root, "idle")
	return root

static func _merge_loco_clips(anim: AnimationPlayer) -> void:
	var lib := load(LOCO_LIBRARY) as AnimationLibrary
	if lib == null:
		return
	var dest := anim.get_animation_library("")
	if dest == null:
		dest = AnimationLibrary.new()
		anim.add_animation_library("", dest)
	for clip_name in lib.get_animation_list():
		if dest.has_animation(clip_name):
			continue
		dest.add_animation(clip_name, lib.get_animation(clip_name).duplicate(true))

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

## In-place Operator cycles measured from planted-foot travel.
## Gameplay move is 3.75 m/s, auto-sprint 5.06, speed boost 5.25.
const OPERATOR_MPS := {
	"walk_forward": 1.20,
	"run_forward": 2.35,
	"strafe_left": 0.48,
	"strafe_right": 0.48,
	"walk_strafe_left": 0.40,
	"walk_strafe_right": 0.40,
	"run_strafe_left": 1.46,
	"run_strafe_right": 1.46,
	"strafe_run_left": 3.67,
	"strafe_run_right": 3.67,
	"strafe_sprint_left": 4.96,
	"strafe_sprint_right": 4.96,
	"walk_backward": 1.03,
	"run_backward": 2.55,
	"backpedal_run": 3.68,
}

static func play(root: Node, anim_name: String, blend := 0.12, speed_scale := 1.0) -> bool:
	var anim := _find_anim(root)
	if anim == null or not anim.has_animation(anim_name):
		return false
	if anim.current_animation != anim_name:
		anim.play(anim_name, blend, speed_scale)
	anim.speed_scale = speed_scale
	return true

## Drive locomotion from gameplay state; legs keep moving while shooting.
static func drive(root: Node, speed: float, strafing: bool, dashing: bool,
		shooting: bool, reloading: bool, flinching: bool, strafe_axis := 0.0, dt := 0.016,
		forward_axis := 1.0, turn_axis := 0.0) -> String:
	var loco := float(root.get_meta("loco_speed", speed))
	loco = lerpf(loco, speed, 1.0 - exp(-11.0 * maxf(dt, 0.001)))
	if speed < 0.05 and loco < 0.12:
		loco = 0.0
	root.set_meta("loco_speed", loco)
	# Start clips from the real speed so a step begins immediately; keep the
	# smoothed speed while slowing down so idle does not snap in.
	var gait := speed if speed >= loco else loco
	var want := "idle"
	if flinching:
		want = "flinch"
	elif dashing:
		want = "dash"
	elif reloading and gait <= 0.4:
		want = "reload"
	elif shooting and gait <= 0.4:
		want = "shoot"
	elif strafing and gait > 0.35:
		want = "strafe"
	elif gait > 2.55:
		want = "run"
	elif gait > 0.28:
		want = "walk"
	if is_operator(String(root.get_meta("character_id", ""))):
		# Operator clip names; reload_pistol is 0.32 s, same as game pose.
		# Flinch plays faster/stronger (Angelo QA: flinch was weak).
		var anim := _find_anim(root)
		var pick := speed if speed > 0.18 else gait
		var turning := absf(turn_axis) > 0.01 and speed < 0.22 and not dashing
		if turning:
			want = "turn_left" if turn_axis > 0.0 else "turn_right"
		elif strafing and pick > 0.35:
			want = _strafe_clip(strafe_axis, pick)
		elif forward_axis < -0.28 and pick > 0.28:
			want = "backpedal_run" if pick > 3.05 else ("run_backward" if pick > 1.85 else "walk_backward")
		var op := {"idle": "aim_idle", "flinch": "flinch_back", "dash": "run_forward",
			"reload": "reload_pistol", "shoot": "shoot_pistol",
			"strafe": _strafe_clip(strafe_axis, gait), "run": "run_forward", "walk": "walk_forward"}
		if op.has(want):
			want = String(op[want])
		var scale := 1.45 if want == "flinch_back" else 1.0
		if OPERATOR_MPS.has(want) and gait > 0.2:
			var cap := 1.35 if want.begins_with("strafe_run") or want.begins_with("strafe_sprint") or want == "backpedal_run" else (3.2 if want.contains("strafe") else 2.25)
			scale = clampf(gait / float(OPERATOR_MPS[want]), 0.72, cap)
		if want.begins_with("turn_"):
			scale = 1.0
			if anim != null and anim.current_animation == want and not anim.is_playing():
				anim.play(want, 0.12, 1.0)
			else:
				play(root, want, 0.16, 1.0)
		else:
			play(root, want, 0.26, scale)
		_advance_phase(root, want, gait, dt)
		return want
	var legacy_scale := 1.0
	if want == "walk" and gait > 0.2:
		legacy_scale = clampf(gait / 1.8, 0.75, 2.0)
	elif want == "run" and gait > 0.2:
		legacy_scale = clampf(gait / 3.4, 0.75, 2.0)
	play(root, want, 0.14, legacy_scale)
	_advance_phase(root, want, gait, dt)
	return want

static func _strafe_clip(strafe_axis: float, gait: float) -> String:
	var side := "left" if strafe_axis < -0.05 else "right"
	if gait > 4.35:
		return "strafe_sprint_%s" % side
	if gait > 2.15:
		return "strafe_run_%s" % side
	if gait > 1.15:
		return "walk_strafe_%s" % side
	return "strafe_%s" % side

static func _advance_phase(root: Node, clip: String, loco: float, dt: float) -> void:
	var phase := float(root.get_meta("loco_phase", 0.0))
	var cycle := 0.34 if clip.begins_with("strafe_run") else (0.28 if clip.begins_with("strafe_sprint") else (0.40 if clip == "backpedal_run" else (0.64 if clip.contains("run") else (0.88 if clip.contains("strafe") else 1.0))))
	if loco > 0.2:
		phase = fposmod(phase + dt / maxf(cycle, 0.2) * maxf(0.7, float(_find_anim(root).speed_scale) if _find_anim(root) else 1.0), 1.0)
	root.set_meta("loco_phase", phase)
	var bob := 0.0
	if loco > 0.25:
		# Clips already bob the pelvis (~18 mm walk, ~49 mm run). Add a little
		# extra so the locked aim pose still reads as a step, without hopping.
		bob = sin(phase * TAU) * lerpf(0.010, 0.018, clampf(loco / 3.75, 0.0, 1.0))
	root.set_meta("loco_bob", bob)

static func apply_step_bob(root: Node) -> void:
	var skel := skeleton_of(root)
	if skel == null:
		return
	var pelvis := skel.find_bone("pelvis")
	if pelvis < 0:
		return
	var bob := float(root.get_meta("loco_bob", 0.0))
	var pose := skel.get_bone_pose_position(pelvis)
	skel.set_bone_pose_position(pelvis, pose + Vector3(0.0, bob, 0.0))
	# Cheap ground snap: if a planted foot sinks, lift the pelvis a little.
	var lift := 0.0
	for foot_name in ["foot_l", "foot_r"]:
		var foot := skel.find_bone(foot_name)
		if foot < 0:
			continue
		var world_y := (skel.global_transform * skel.get_bone_global_pose(foot).origin).y
		if world_y < -0.01:
			lift = maxf(lift, -world_y)
	if lift > 0.0:
		pose = skel.get_bone_pose_position(pelvis)
		skel.set_bone_pose_position(pelvis, pose + Vector3(0.0, minf(lift, 0.04), 0.0))
