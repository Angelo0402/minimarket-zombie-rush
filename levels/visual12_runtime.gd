extends Node
## Completes any missing Visual12 coverage on the live night map.
## Muse owns 01-04, Dot owns 05/09/11/12, Grok owns 06/07/08/10.
const Apply := preload("res://levels/visual12_apply.gd")
const SoftShadows := preload("res://lighting/dot_soft_shadows.gd")
const Bloom := preload("res://lighting/dot_bloom.gd")
const Aces := preload("res://lighting/dot_aces.gd")
const Settings := preload("res://menu/control_settings.gd")

func _ready() -> void:
	call_deferred("_apply")

func _apply() -> void:
	var level := get_parent() as Node3D
	if level == null:
		return
	var profile := Settings.read_visual_profile(Settings.read())
	Apply.apply(level)
	SoftShadows.install(level, profile)
	for child in level.get_children():
		if child is WorldEnvironment and child.environment != null:
			Aces.apply(child.environment, profile)
			Bloom.apply(child.environment, profile)
			break
	var fx := get_node_or_null("/root/AtmosphereFx")
	if fx and fx.has_method("set_quality"):
		fx.set_quality(0 if profile == "performance" else 1)
