extends SceneTree
## Angelo 2026-12-20 PRUEBA asiento Gameplay, modelos menos blocky (foto):
## normal zombies smaller than the player, brute widest/longest reach and
## boss huge on purpose; door/window/ground entries cross only through
## real openings with NO wall traspaso or art teleport (the wall guard
## previously held window art on the street face, then popped it inside);
## attack hands meet the player at the contact tick for the round
## silhouette instead of damaging through visible air.
var fails: Array[String] = []
const BODY_R := 0.24
const REACH := {"walker": 0.74, "runner": 0.82, "brute": 1.12}
const CONTACT_T := {"walker": 0.487, "runner": 0.341, "brute": 0.744}

func check(n: String, c: bool) -> void:
	print("ZROUND ", n, "=", c)
	if not c: fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func clear_actors(g) -> void:
	for a in g.wave_actors:
		g.clear_entry_mound(a)
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()

func segment_hits_solid(g, a: Vector3, b: Vector3, s: float) -> bool:
	for h in [0.05, 0.71, 1.30]:
		var pa := Vector3(a.x, a.y + h * s, a.z)
		var pb := Vector3(b.x, b.y + h * s, b.z)
		for raw in g.map_boxes:
			var body := AABB(raw.position - Vector3(BODY_R, 0, BODY_R),
				raw.size + Vector3(BODY_R * 2.0, 0, BODY_R * 2.0))
			if body.has_point(pa) or body.intersects_segment(pa, pb) != null:
				return true
	return false

## Walk one entry; returns [completed, root_hit_solid, max_art_offset,
## max_art_jump_per_frame, end_pos]. Art offset is the wall guard's
## skeleton translation: a traspaso/pop shows up as a large jump.
func walk_entry(g, a: Node3D) -> Array:
	var rig: Node3D = a.get_node("CharacterSkeleton")
	var hit := false
	var prev: Vector3 = a.position
	var prev_off := Vector3.ZERO
	var max_off := 0.0
	var max_jump := 0.0
	for i in 900:
		if not a.has_meta("entering_through"):
			break
		g.process_wave(1.0 / 60.0)
		rig._process(1.0 / 60.0) # skeleton guard, deterministic (no live tick)
		if String(a.get_meta("entering_kind", "")) != "ground" or a.position.y > -0.05:
			if segment_hits_solid(g, prev, a.position, a.scale.y):
				hit = true
		prev = a.position
		max_off = maxf(max_off, rig.position.length())
		max_jump = maxf(max_jump, rig.position.distance_to(prev_off))
		prev_off = rig.position
	return [not a.has_meta("entering_through"), hit, max_off, max_jump, a.position]

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	# Proportions: normals smaller than player, brute biggest normal,
	# boss huge on purpose, brute still fits the door frame height.
	check("walker_smaller_than_player", g.zombie_scale("walker") < g.player.scale.y)
	check("runner_smaller_than_player", g.zombie_scale("runner") < g.player.scale.y)
	check("brute_biggest_normal", g.zombie_scale("brute") > g.zombie_scale("walker")
		and g.zombie_scale("walker") > g.zombie_scale("runner"))
	check("boss_huge", g.zombie_scale("brute", true) > g.zombie_scale("brute") * 1.4)
	check("brute_fits_door_height", 1.78 * g.zombie_scale("brute") < 3.08)
	g.player.position = Vector3(0, 0, 26)
	# Entries through real openings: no root solid cross, no art pop.
	var cases := [[0, "brute", "door"], [1, "runner", "window"], [2, "runner", "window"],
		[1, "walker", "window"], [3, "walker", "ground"], [4, "walker", "ground"]]
	for spec in cases:
		clear_actors(g)
		g.entry_cursor = spec[0]
		var spawned: bool = g.spawn_at_entry(spec[1], 0)
		check("%s_%s_spawn" % [spec[2], spec[1]], spawned)
		if not spawned:
			continue
		var a: Node3D = g.wave_actors.back()
		var res: Array = await walk_entry(g, a)
		print("ZROUND entry ", spec, " max_off=", res[2], " max_jump=", res[3], " end=", res[4])
		check("%s_%s_completes" % [spec[2], spec[1]], res[0])
		check("%s_%s_no_wall_traspaso" % [spec[2], spec[1]], not res[1])
		check("%s_%s_no_art_pop" % [spec[2], spec[1]], float(res[2]) < 0.10 and float(res[3]) < 0.10)
		if spec[2] in ["door", "window"]:
			check("%s_%s_ends_inside" % [spec[2], spec[1]], (res[4] as Vector3).z < g.DOOR_Z - 0.5)
	# Solid pier still stops the art: walker aimed at the pier between
	# door and window must be held by the guard, never cross the plane.
	clear_actors(g)
	g.spawn_wave_actor("walker", Vector3(2.65, 0, 10.0), 0)
	var rogue: Node3D = g.wave_actors.back()
	rogue.rotation.y = PI
	var rig: Node3D = rogue.get_node("CharacterSkeleton")
	var guard_held := false
	for i in 60:
		g.step_around_cars(rogue, Vector3.FORWARD, 0.034)
		load("res://zombie_motion.gd").animate(rogue, "walker", 1.0, -1.0, 0.0, 1.0 / 60.0)
		rig._process(1.0 / 60.0)
		if rig.position.length() > 0.01:
			guard_held = true
	print("ZROUND pier root=", rogue.position, " guard_held=", guard_held)
	check("pier_root_never_crosses", rogue.position.z > g.DOOR_Z)
	check("pier_guard_holds_art", guard_held)
	# Attack reach: at the contact tick the striking hand (driver plus
	# hand art extent) must land within a torso radius of the contact
	# distance, for every kind, brute longest.
	var Motion = load("res://zombie_motion.gd")
	for kind in ["walker", "runner", "brute"]:
		clear_actors(g)
		g.spawn_wave_actor(kind, Vector3(0, 0, 14), 0)
		var a: Node3D = g.wave_actors.back()
		for i in 90:
			Motion.animate(a, kind, 0.0, CONTACT_T[kind], 0.0, 1.0 / 60.0)
		await process_frame
		var hand_fwd := 0.0
		for sfx in ["L", "R"]:
			var hand: Node3D = a.get_node("Body/Arm" + sfx + "/Forearm" + sfx + "/Hand" + sfx)
			hand_fwd = maxf(hand_fwd, hand.global_position.z - a.position.z)
		hand_fwd += 0.22 * a.scale.y # hand art extent past the driver
		var contact_dist: float = REACH[kind] + 0.26
		print("ZROUND reach ", kind, " hand_fwd=", hand_fwd, " contact_dist=", contact_dist)
		check(kind + "_hand_meets_player", hand_fwd >= contact_dist - 0.42
			and hand_fwd <= contact_dist)
	print("ZROUND RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
