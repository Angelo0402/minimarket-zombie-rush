extends RefCounted

# Native fall still owns the hidden driver, drops, blood and eventual actor cleanup.
static func play(a: Node3D, _native_fall: Tween) -> void:
	if not is_instance_valid(a) or not a.is_inside_tree() or a.has_meta(&"custodian_death_started"):
		return
	if not a.has_meta(&"boss_visual") or not a.has_meta(&"boss_player"):
		return
	var visual := a.get_meta(&"boss_visual") as Node3D
	var player := a.get_meta(&"boss_player") as AnimationPlayer
	var clips: Dictionary = a.get_meta(&"boss_clips", {})
	var key := StringName(clips.get(&"Defeat", ""))
	if not is_instance_valid(visual) or not is_instance_valid(player) or key == &"" or not player.has_animation(key):
		return
	var length := player.get_animation(key).length
	if length <= 0.0:
		return
	a.set_meta(&"custodian_death_started", true)
	a.set_meta(&"boss_clip", &"Defeat")
	# Ignore the driver's second rotation without detaching the mount from its owner.
	var world := visual.global_transform
	visual.top_level = true
	visual.global_transform = world
	player.play(key, 0.0)
	player.pause()
	player.seek(0.0, true, true)
	var defeat := a.create_tween()
	defeat.tween_method(func(seconds: float) -> void:
		if is_instance_valid(player):
			player.seek(seconds, true, true)
	, 0.0, length, length)
