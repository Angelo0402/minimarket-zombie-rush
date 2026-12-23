extends RefCounted
## Presentation only; do not replace actor drivers, collision, or combat authority.
## Old Quaternius male/female slots deleted 2026-12-22 (Angelo): zombie10
## (art/zombies/muse) is the only normal-zombie visual. No fallback model.

static func equip(actor: Node3D, _allow_muse: bool = true) -> bool:
	if actor.has_meta(&"walker_visual"):
		return true
	var equipped:bool=preload("res://levels/open_world_muse_zombie_skin.gd").equip(actor)
	if equipped:
		preload("res://levels/open_world_zombie_readability.gd").apply(actor)
	return equipped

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
	if actor.has_meta(&"zombie_readability"):actor.remove_meta(&"zombie_readability")
