extends RefCounted
## Angelo's 5 characters (Blender, 36 bones each). Same GLB in lobby and match.
## Selection persists in user://wardrobe.cfg [character] id; co-op exchanges the id.
const IDS: Array[String] = ["tactical", "rescue", "police", "medic", "military"]
const NAMES := {"tactical": "Tactical", "rescue": "Orange Rescue", "police": "Police",
	"medic": "Medic", "military": "Military Tanks"}
const BONE_COUNT := 36
const ANIMS: Array[String] = ["idle", "walk", "run", "strafe", "dash", "shoot", "reload", "flinch"]

static func path_for(id: String) -> String:
	return "res://characters/angelo/%s.glb" % (id if IDS.has(id) else IDS[0])

static func selected_id() -> String:
	var cfg := ConfigFile.new()
	if cfg.load("user://wardrobe.cfg") == OK:
		var id := String(cfg.get_value("character", "id", IDS[0]))
		if IDS.has(id):
			return id
	return IDS[0]

static func select(id: String) -> String:
	var clean := id if IDS.has(id) else IDS[0]
	var cfg := ConfigFile.new()
	cfg.load("user://wardrobe.cfg")
	cfg.set_value("character", "id", clean)
	cfg.save("user://wardrobe.cfg")
	return clean

## Spawn one character instance. Returns root Node3D with meta character_id,
## skeleton (36 bones) and AnimationPlayer, or null if the GLB is missing.
static func spawn(id: String) -> Node3D:
	var packed := load(path_for(id)) as PackedScene
	if packed == null:
		return null
	var root := packed.instantiate() as Node3D
	if root == null:
		return null
	root.name = "AngeloCharacter"
	root.set_meta("character_id", id if IDS.has(id) else IDS[0])
	var anim := _find_anim(root)
	if anim != null:
		for a in ANIMS:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["idle", "walk", "run", "strafe"] else Animation.LOOP_NONE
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

static func play(root: Node, anim_name: String, blend := 0.12) -> bool:
	var anim := _find_anim(root)
	if anim == null or not anim.has_animation(anim_name):
		return false
	if anim.current_animation != anim_name:
		anim.play(anim_name, blend)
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
	play(root, want)
	return want
