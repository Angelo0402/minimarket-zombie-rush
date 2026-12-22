extends SceneTree
## Zombie10 legs gate: pelvis height per clip keeps stance feet on the
## Idle ground line (measured foot minY Idle -0.070, Walk was -0.116).
## Pelvis Y minima after fix: Walk >= 0.74, Run >= 0.75, Attack >= 0.77.
const PATHS := ["res://art/zombies/muse/cajero_nocturno.glb",
	"res://art/zombies/muse/repartidora_freezer.glb"]
const MIN_PELVIS_Y := {"Walk": 0.74, "Run": 0.75, "Attack": 0.77}

func _initialize() -> void:
	run.call_deferred()

func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for c in node.get_children():
		var hit := _find(c, type)
		if hit != null:
			return hit
	return null

func run() -> void:
	var ok := true
	for path in PATHS:
		var inst := (load(path) as PackedScene).instantiate()
		root.add_child(inst)
		await process_frame
		var player := _find(inst, "AnimationPlayer") as AnimationPlayer
		for clip in MIN_PELVIS_Y:
			var anim := player.get_animation(clip)
			var min_y := 9.9
			for t in anim.get_track_count():
				if anim.track_get_type(t) != Animation.TYPE_POSITION_3D:
					continue
				if not String(anim.track_get_path(t)).ends_with("pelvis"):
					continue
				for k in anim.track_get_key_count(t):
					min_y = minf(min_y, (anim.track_get_key_value(t, k) as Vector3).y)
			var good: bool = min_y >= float(MIN_PELVIS_Y[clip]) and min_y < 9.0
			ok = ok and good
			print("ZOMBIE10_LEGS ", path.get_file(), " ", clip,
				" pelvis_min_y=", snappedf(min_y, 0.001), " pass=", good)
		inst.queue_free()
		await process_frame
	print("ZOMBIE10_LEGS pass=", ok)
	quit(0 if ok else 1)
