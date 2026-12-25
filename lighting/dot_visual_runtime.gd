extends Node
## Render-only pass. Uses the active gameplay Environment after the parent is ready.
const Settings := preload("res://menu/control_settings.gd")
const SoftShadows := preload("res://lighting/dot_soft_shadows.gd")
const Fresnel := preload("res://lighting/dot_fresnel_rim.gd")
const Bloom := preload("res://lighting/dot_bloom.gd")
const Aces := preload("res://lighting/dot_aces.gd")
const ACTOR_POLL_SECONDS := 0.25

var profile := "balanced"
var _level: Node3D
var _tracked: Dictionary = {}
var _elapsed := 0.0
var _initialized := false

func _ready() -> void:
	set_process(false)
	call_deferred("_initialize")

func _initialize() -> void:
	if _initialized:
		return
	_level = get_parent() as Node3D
	if not is_instance_valid(_level):
		return
	_initialized = true
	apply_profile(Settings.read_visual_profile(Settings.read()))
	set_process(true)

func apply_profile(value: String) -> void:
	profile = Settings.normalize_visual_profile(value)
	if not _initialized or not is_instance_valid(_level):
		return
	SoftShadows.install(_level, profile)
	for child in _level.get_children():
		if child is WorldEnvironment and child.environment != null:
			Aces.apply(child.environment, profile)
			Bloom.apply(child.environment, profile)
			break
	# Restore every previously styled actor even if it is now in a hidden sector.
	for id in _tracked.keys():
		var actor := (_tracked[id] as WeakRef).get_ref() as Node3D
		if is_instance_valid(actor):
			Fresnel.apply(actor, profile if _ordinary_walker(actor) else "performance")
	_tracked.clear()
	refresh_actors()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= ACTOR_POLL_SECONDS:
		_elapsed = 0.0
		refresh_actors()

func _ordinary_walker(actor: Node3D) -> bool:
	return is_instance_valid(actor) and actor.get_meta(&"kind", "") == "walker" and not actor.get_meta(&"roof_boss", false) and not actor.get_meta(&"night_elite", false) and not actor.has_meta(&"firehound") and not actor.has_meta(&"crawler")

func refresh_actors() -> void:
	if not _initialized or not is_instance_valid(_level) or not ("wave_actors" in _level):
		return
	for id in _tracked.keys():
		var actor := (_tracked[id] as WeakRef).get_ref() as Node3D
		if not is_instance_valid(actor):
			_tracked.erase(id)
		elif not _ordinary_walker(actor):
			Fresnel.apply(actor, "performance")
			_tracked.erase(id)
	if profile == "performance":
		return
	for actor: Node3D in _level.get("wave_actors"):
		if not _ordinary_walker(actor) or not actor.has_meta(&"walker_mesh"):
			continue
		var id := actor.get_instance_id()
		if not _tracked.has(id):
			Fresnel.apply(actor, profile)
			_tracked[id] = weakref(actor)
