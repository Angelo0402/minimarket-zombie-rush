extends SceneTree
## Angelo 2026-12-20 PRUEBA agente 4/6: normal zombies smaller than player/door,
## boss big; door/window/ground entries animated, never pop in from nothing.
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("ZSCALE ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func clear_actors(g) -> void:
	for a in g.wave_actors:
		g.clear_entry_mound(a)
		a.queue_free()
	g.wave_actors.clear()
func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var rig_h := 1.78 # base character rig height (head top)
	var player_h: float = rig_h * g.player.scale.y
	var door_h := 3.08 # lintel bottom
	check("walker_smaller_than_player", rig_h * g.zombie_scale("walker") < player_h)
	check("runner_smaller_than_player", rig_h * g.zombie_scale("runner") < player_h)
	check("walker_well_under_door", rig_h * g.zombie_scale("walker") < door_h * 0.55)
	check("brute_smaller_than_player_fits_door", rig_h * g.zombie_scale("brute") < player_h and rig_h * g.zombie_scale("brute") < door_h)
	check("brute_tallest_normal_zombie", g.zombie_scale("brute") > g.zombie_scale("walker") and g.zombie_scale("walker") > g.zombie_scale("runner"))
	check("boss_big", rig_h * g.zombie_scale("brute", true) > rig_h * g.zombie_scale("brute") * 1.4)
	# Entry kinds exist; brute never routed through window/ground.
	var kinds := {}
	for e in g.ENTRY_POINTS: kinds[String(e[2])] = true
	check("entries_door_window_ground", kinds.has("door") and kinds.has("window") and kinds.has("ground"))
	var brute_ok := true
	for c in range(g.ENTRY_POINTS.size()):
		g.entry_cursor = c
		var e: Array = g.pick_entry("brute")
		if e.is_empty() or String(e[2]) in ["window", "ground"]: brute_ok = false
	check("brute_door_gate_only", brute_ok)
	g.player.position = Vector3(-6, 0, 20)
	# Ground: buried start + mound, rises over time, ends standing, mound gone.
	clear_actors(g)
	g.entry_cursor = 3
	check("ground_spawn", g.spawn_at_entry("walker", 0))
	var a: Node3D = g.wave_actors.back()
	check("ground_kind", String(a.get_meta("entering_kind")) == "ground")
	check("ground_buried_start", a.position.y < -1.0)
	check("ground_mound_present", is_instance_valid(a.get_meta("entering_mound", null)))
	var y0: float = a.position.y
	for i in 30: g.process_wave(1.0 / 60.0)
	check("ground_rising_animated", a.position.y > y0 + 0.4 and a.position.y < 0.05)
	for i in 600:
		if not a.has_meta("entering_through"): break
		g.process_wave(1.0 / 60.0)
	check("ground_entry_completes", not a.has_meta("entering_through") and absf(a.position.y) < 0.01)
	check("ground_mound_cleaned", not a.has_meta("entering_mound"))
	check("ground_actor_small_scale", absf(a.scale.y - g.WALKER_SCALE) < 0.001)
	# Door: shoulder-push lean while crossing.
	clear_actors(g)
	g.entry_cursor = 0
	check("door_spawn", g.spawn_at_entry("walker", 0))
	a = g.wave_actors.back()
	check("door_kind", String(a.get_meta("entering_kind")) == "door")
	var max_lean := 0.0
	for i in 600:
		if not a.has_meta("entering_through"): break
		g.process_wave(1.0 / 60.0)
		max_lean = maxf(max_lean, absf(a.rotation.x))
	check("door_push_lean_animated", max_lean > 0.08)
	check("door_entry_completes", not a.has_meta("entering_through"))
	# Window: climb arc lifts body over the sill.
	clear_actors(g)
	g.entry_cursor = 1
	check("window_spawn", g.spawn_at_entry("runner", 0))
	a = g.wave_actors.back()
	check("window_kind", String(a.get_meta("entering_kind")) == "window")
	check("runner_small_scale", absf(a.scale.y - g.RUNNER_SCALE) < 0.001)
	var max_y := 0.0
	for i in 600:
		if not a.has_meta("entering_through"): break
		g.process_wave(1.0 / 60.0)
		max_y = maxf(max_y, a.position.y)
	check("window_climb_arc", max_y > 0.25)
	check("window_entry_completes", not a.has_meta("entering_through") and absf(a.position.y) < 0.01)
	print("ZSCALE RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
