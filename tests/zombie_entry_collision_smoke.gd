extends SceneTree
## Angelo 2026-12-20 PRUEBA: a zombie NEVER crosses a solid wall while
## entering (door/window/ground/gate). Every entry route is walked step by
## step through the real process_wave and each step segment is tested at
## foot/waist/head height against every solid map box + car volume grown by
## the body radius. Also: a route aimed straight at a solid pier must be
## stopped/rerouted by the entry collision guard, never pass the wall plane.
var fails: Array[String] = []
const BODY_R := 0.24
func check(n: String, c: bool) -> void:
	print("ZCOLL ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func clear_actors(g) -> void:
	for a in g.wave_actors:
		g.clear_entry_mound(a)
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
## True if the body segment a->b (actor scale s, base heights a.y/b.y)
## intersects any solid volume. Floors/canopies sit outside sample heights.
func segment_hits_solid(g, a: Vector3, b: Vector3, s: float) -> bool:
	for h in [0.05, 0.71, 1.30]:
		var pa := Vector3(a.x, a.y + h * s, a.z)
		var pb := Vector3(b.x, b.y + h * s, b.z)
		for raw in g.map_boxes:
			var body := AABB(raw.position - Vector3(BODY_R, 0, BODY_R),
				raw.size + Vector3(BODY_R * 2.0, 0, BODY_R * 2.0))
			if body.has_point(pa) or body.intersects_segment(pa, pb) != null:
				return true
		for car in g.cars:
			var body: AABB = car.volume
			body = AABB(body.position - Vector3(BODY_R, 0, BODY_R),
				body.size + Vector3(BODY_R * 2.0, 0, BODY_R * 2.0))
			if body.has_point(pa) or body.intersects_segment(pa, pb) != null:
				return true
	return false
## Walk one entering actor to completion; returns [completed, hit_solid, end_pos]
func walk_entry(g, a: Node3D, max_steps := 900) -> Array:
	var hit := false
	var prev: Vector3 = a.position
	for i in max_steps:
		if not a.has_meta("entering_through"):
			break
		g.process_wave(1.0 / 60.0)
		# Ground rise is vertical inside the mound: only test once standing.
		if String(a.get_meta("entering_kind", "")) != "ground" or a.position.y > -0.05:
			if segment_hits_solid(g, prev, a.position, a.scale.y):
				hit = true
		prev = a.position
	return [not a.has_meta("entering_through"), hit, a.position]
func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.player.position = Vector3(0, 0, 26) # far: pick_entry never skips for proximity
	# Every fixed entry route, walked for real.
	for idx in range(g.ENTRY_POINTS.size()):
		var e: Array = g.ENTRY_POINTS[idx]
		var kind := "runner" if String(e[2]) == "window" else "walker"
		clear_actors(g)
		g.entry_cursor = idx
		var spawned: bool = g.spawn_at_entry(kind, 0)
		check("entry_%d_%s_spawn" % [idx, e[2]], spawned)
		if not spawned:
			continue
		var a: Node3D = g.wave_actors.back()
		check("entry_%d_kind" % idx, String(a.get_meta("entering_kind")) == String(e[2]))
		var start: Vector3 = a.position
		var res: Array = walk_entry(g, a)
		var end: Vector3 = res[2]
		print("ZCOLL entry ", idx, " ", e[2], " start=", start, " end=", end)
		check("entry_%d_no_solid_cross" % idx, not res[1])
		check("entry_%d_completes" % idx, res[0])
		if String(e[2]) in ["door", "window"]:
			check("entry_%d_ends_inside" % idx, end.z < g.DOOR_Z - 0.5)
		else:
			check("entry_%d_ends_outside" % idx, end.z > g.DOOR_Z + 0.5)
	# Brute through the door frame (never window/ground).
	clear_actors(g)
	g.entry_cursor = 0
	check("brute_door_spawn", g.spawn_at_entry("brute", 0))
	var brute: Node3D = g.wave_actors.back()
	var bres: Array = walk_entry(g, brute)
	check("brute_door_no_solid_cross", not bres[1])
	check("brute_door_completes_inside", bres[0] and (bres[2] as Vector3).z < g.DOOR_Z - 0.5)
	# Guard negative control: route aimed at the solid pier between door and
	# window (x=2.32). It must never cross the wall plane z=DOOR_Z at that x;
	# rerouting through a real opening is the only way inside.
	clear_actors(g)
	g.spawn_wave_actor("walker", Vector3(2.32, 0, 10.6), 0)
	var rogue: Node3D = g.wave_actors.back()
	rogue.set_meta("entering_from", Vector3(2.32, 0, 10.6))
	rogue.set_meta("entering_through", Vector3(2.32, 0, 7.9))
	rogue.set_meta("entering_kind", "door")
	var crossed_solid := false
	var prev: Vector3 = rogue.position
	for i in 900:
		if not rogue.has_meta("entering_through"):
			break
		g.process_wave(1.0 / 60.0)
		if segment_hits_solid(g, prev, rogue.position, rogue.scale.y):
			crossed_solid = true
		prev = rogue.position
	print("ZCOLL rogue end=", rogue.position, " entering=", rogue.has_meta("entering_through"))
	check("guard_never_crosses_solid", not crossed_solid)
	check("guard_reroutes_or_stops_outside",
		not rogue.has_meta("entering_through") or rogue.position.z > g.DOOR_Z)
	# Night District is an open arena (district 9, own geometry): its sites
	# are perimeter pockets guarded by horde_site_clear + this same entry
	# guard, not minimarket wall routes. Covered by the rogue-pier control.
	print("ZCOLL RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
