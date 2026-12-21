extends SceneTree
## Opt guard smoke (PRUEBA): lobby pose joint cache + refresh guards keep
## identical visible state while skipping per-frame string rebuilds.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/opt_refresh_guard_smoke.gd
const Presets := preload("res://coop/character_presets.gd")
var fails: Array[String] = []

func check(n: String, c: bool) -> void:
	print("OPTGUARD ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# Pose cache: first pose builds 14-joint cache, later poses reuse it and
	# still move joints; ready pose differs from idle.
	var av: Node3D = Presets.build_avatar("hero_a", 1)
	root.add_child(av)
	av.set_meta("pose_phase", 0.0)
	Presets.pose(av, 1.25, false)
	var joints: Array = av.get_meta("pose_joints", [])
	check("pose_cache_14", joints.size() == 14 and joints[0] != null)
	var arm := joints[2] as Node3D
	var idle_z := arm.rotation.z
	Presets.pose(av, 1.25, true)
	check("pose_ready_moves_arm", absf(arm.rotation.z - idle_z) > 1.0)
	check("pose_cache_reused", (av.get_meta("pose_joints", []) as Array) == joints)
	# Microbench (VM, relative only): 5 avatars x 600 poses cached.
	var avatars: Array = [av]
	for i in 4:
		var extra: Node3D = Presets.build_avatar("hero_b", i)
		root.add_child(extra)
		avatars.append(extra)
	var t0 := Time.get_ticks_usec()
	for f in 600:
		for a in avatars:
			Presets.pose(a, float(f) / 60.0, f % 2 == 0)
	var usec := Time.get_ticks_usec() - t0
	print("OPTGUARD pose_5x600_usec=", usec, " per_frame_usec=", usec / 600)
	check("pose_bench_done", usec > 0)
	for a in avatars:
		a.free()
	# Lobby refresh guard: displayed clock tracks ceil of phase timer.
	var lobby: Node = (load("res://coop/coop_lobby.tscn") as PackedScene).instantiate()
	root.add_child(lobby)
	await process_frame
	await process_frame
	lobby.session.phase = "lobby"
	lobby.session.lobby_left = 59.2
	check("lobby_clock_ceil", lobby._displayed_clock() == 60)
	lobby._refresh()
	check("lobby_refresh_stamps", lobby._refresh_clock == 60 and lobby._refresh_phase == "lobby")
	var timer_before: String = lobby.timer_label.text
	lobby.session.lobby_left = 58.9
	lobby._refresh()
	check("lobby_timer_updates_on_second", lobby.timer_label.text != timer_before and lobby._refresh_clock == 59)
	lobby.free()
	# Match refresh guard: grenade/alarm text updates on change, cache stamps.
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.grenades = 2
	game.refresh()
	check("grenade_text", game.throw_button.text == "GRENADE  2" and not game.throw_button.disabled)
	game.grenades = 0
	game.refresh()
	check("grenade_zero_disabled", game.throw_button.text == "GRENADE  0" and game.throw_button.disabled)
	game.grenades = 3
	game.refresh()
	check("grenade_reenabled", game.throw_button.text == "GRENADE  3" and not game.throw_button.disabled)
	game.free()
	print("OPTGUARD ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
