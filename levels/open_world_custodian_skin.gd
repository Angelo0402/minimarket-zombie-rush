extends RefCounted
## Additional R11 boss visual. Never substitutes an unapproved asset.
const MODEL := "res://art/zombies/custodian/custodian_v7.glb"
const CLIPS := {
	&"Idle": &"V7_Idle_DRAFT", &"Walk": &"V7_Walk_DRAFT", &"Punch": &"V7_Attack_DRAFT",
	&"RecieveHit": &"V7_Hit_DRAFT", &"Defeat": &"V7_Death_DRAFT",
	&"FireballCast": &"V7_FireballCast_DRAFT", &"GroundAscent": &"V7_GroundAscent_DRAFT"
}

static func equip(actor: Node3D) -> bool:
	if actor.has_meta(&"boss_visual"):
		return actor.get_meta(&"boss_model_path", "") == MODEL
	var legacy := actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if legacy == null or not ResourceLoader.exists(MODEL):
		push_error("Custodian: missing combat rig or approved GLB")
		return false
	var scene := load(MODEL) as PackedScene
	if scene == null:
		return false
	var source := scene.instantiate() as Node3D
	if source == null:
		return false
	var meshes := source.find_children("*", "MeshInstance3D", true, false)
	var rigs := source.find_children("*", "Skeleton3D", true, false)
	var players := source.find_children("*", "AnimationPlayer", true, false)
	if meshes.size() != 1 or rigs.size() != 1 or players.size() != 1:
		return _reject(source, "expected one mesh, rig and animation player")
	var mesh := meshes[0] as MeshInstance3D
	var rig := rigs[0] as Skeleton3D
	var player := players[0] as AnimationPlayer
	if rig.get_bone_count() != 43 or mesh.skin == null or mesh.get_node_or_null(mesh.skeleton) != rig:
		return _reject(source, "invalid skin or rig")
	for clip in CLIPS.values():
		if not player.has_animation(clip):
			return _reject(source, "missing clip: " + String(clip))
	var old_meshes := actor.find_children("*", "MeshInstance3D", true, false)
	var mount := Node3D.new()
	mount.name = "CustodianWeightedVisual"
	# GLB is authored at 3 m, feet on y=0, facing actor +Z.
	mount.scale = Vector3.ONE / 1.75
	mount.add_child(source)
	actor.add_child(mount)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play(CLIPS[&"Idle"])
	player.advance(0.0)
	for old in old_meshes:
		(old as MeshInstance3D).hide()
	legacy.hide()
	actor.set_meta(&"boss_model_path", MODEL)
	actor.set_meta(&"boss_visual", mount)
	actor.set_meta(&"boss_mesh", mesh)
	actor.set_meta(&"boss_rig", rig)
	actor.set_meta(&"boss_player", player)
	actor.set_meta(&"boss_clips", CLIPS)
	return true

static func _reject(source: Node3D, reason: String) -> bool:
	push_error("Custodian: " + reason)
	source.free()
	return false
