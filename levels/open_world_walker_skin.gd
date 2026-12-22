extends RefCounted
## Presentation only; do not replace actor drivers, collision, or combat authority.
const FEMALE := "res://art/zombies/zombie-female-godot.glb"
const MALE := "res://art/zombies/zombie-male-godot.glb"
const STYLE := preload("res://levels/open_world_walker_style.gd")
const BOUNDS := preload("res://levels/open_world_boss_skin.gd")
const GroundPose := preload("res://levels/open_world_walker_ground_pose.gd")
const KEYS := [&"Idle", &"Walk", &"Punch", &"RecieveHit", &"Defeat"]

static func equip(actor: Node3D, allow_muse: bool = true) -> bool:
	if actor.has_meta(&"walker_visual"):
		return true
	if allow_muse and preload("res://levels/open_world_muse_zombie_skin.gd").equip(actor): return true
	var slot := int(actor.get_meta(&"alarm_slot",0))
	var model := FEMALE if posmod(slot,2)==0 else MALE
	var legacy := actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if not legacy or not actor.is_inside_tree() or not ResourceLoader.exists(model):
		return false
	var packed := load(model) as PackedScene
	if not packed: return false
	var src := packed.instantiate() as Node3D
	var meshes := src.find_children("*","MeshInstance3D",true,false)
	var rigs := src.find_children("*","Skeleton3D",true,false)
	var players := src.find_children("*","AnimationPlayer",true,false)
	if meshes.size()!=1 or rigs.size()!=1 or players.size()!=1:
		src.free()
		return false
	var mesh := meshes[0] as MeshInstance3D
	var rig := rigs[0] as Skeleton3D
	var player := players[0] as AnimationPlayer
	var clips := {}
	for key in KEYS:
		for clip in player.get_animation_list():
			if clip == key or String(clip).ends_with("|"+String(key)):
				clips[key]=clip
				break
	if clips.size()!=KEYS.size() or rig.get_bone_count()!=23 or not mesh.mesh or not mesh.skin or mesh.get_node_or_null(mesh.skeleton)!=rig:
		src.free()
		return false
	var previous := {}
	for old in actor.find_children("*","MeshInstance3D",true,false):
		previous[old]=old.visible
	previous[legacy]=legacy.visible
	var mount := Node3D.new()
	mount.name="WalkerWeightedVisual"
	mount.hide()
	actor.add_child(mount)
	mount.add_child(src)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play(clips[&"Idle"])
	player.advance(0.0)
	rig.force_update_all_bone_transforms()
	mount.remove_child(src)
	var box := BOUNDS._skinned_bounds(mesh,StringName("walker_idle:"+model))
	if not box.size.is_finite() or box.size.y<0.25:
		src.free()
		mount.free()
		return false
	var factor := 1.70/box.size.y
	if box.size.x*factor>1.50 or box.size.z*factor>1.15:
		src.free()
		mount.free()
		return false
	src.scale *= factor
	src.position -= Vector3(box.get_center().x,box.position.y,box.get_center().z)*factor
	mount.add_child(src)
	for old in previous:
		old.hide()
	var runner:bool=actor.get_meta(&"kind","")=="runner"
	STYLE.apply(src,slot,runner)
	preload("res://levels/open_world_zombie_detail.gd").apply(src,slot,runner)
	preload("res://levels/open_world_zombie_face_detail.gd").apply(src,slot,runner)
	actor.set_meta(&"walker_visual",mount)
	actor.set_meta(&"walker_mesh",mesh)
	actor.set_meta(&"walker_rig",rig)
	actor.set_meta(&"walker_player",player)
	actor.set_meta(&"walker_clips",clips)
	actor.set_meta(&"walker_model_path",model)
	actor.set_meta(&"walker_idle_bounds",AABB(Vector3(-box.size.x*factor/2,0,-box.size.z*factor/2),box.size*factor))
	actor.set_meta(&"walker_previous_visibility",previous)
	player.play(clips[&"Idle"])
	player.advance(0.0)
	# Seed the submerged pose before the weighted model can render a frame.
	if actor.has_meta(&"d1_ground_elapsed"):
		GroundPose.apply(actor, 0.0)
	mount.show()
	return true

static func restore(actor:Node3D)->void:
	if not actor.has_meta(&"walker_visual"): return
	var mount := actor.get_meta(&"walker_visual") as Node3D
	var previous:Dictionary=actor.get_meta(&"walker_previous_visibility",{})
	for old in previous:
		if is_instance_valid(old): old.visible=previous[old]
	if is_instance_valid(mount):
		mount.hide()
		mount.queue_free()
	for key in [&"muse_zombie",&"walker_bone_aliases",&"walker_visual",&"walker_mesh",&"walker_rig",&"walker_player",&"walker_clips",&"walker_model_path",&"walker_idle_bounds",&"walker_previous_visibility",&"walker_clip",&"walker_cycle",&"walker_last_position",&"walker_dead"]:
		if actor.has_meta(key): actor.remove_meta(key)
