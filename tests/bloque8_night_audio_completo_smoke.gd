extends SceneTree
## Bloque8 Feel completo: night_audio ambient main loop + fade-in,
## intensity by phase, dogs/mixed alarm, boss sting, duck shot/hurt/blast,
## cleared swell, down/revived, ambient enable gate. Real main scene.
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("B8_NIGHT ", n, "=", c)
	if not c: fails.append(n)
func wait_frames(n: int) -> void:
	for i in range(n): await process_frame
func min_db_over(na: Node, n: int) -> float:
	var m: float = na.ambient.volume_db
	for i in range(n):
		await process_frame
		m = minf(m, na.ambient.volume_db)
	return m
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false) # enemies must not kill/restart mid-test
	await process_frame
	var na: Node = g.night_audio
	check("node", is_instance_valid(na))
	if not is_instance_valid(na):
		print("B8_NIGHT RESULT FAIL ", fails); quit(1); return
	check("streams_bus", na.ambient.stream != null and na.dog.stream != null \
		and na.boss.stream != null and na.ambient.bus == &"World SFX")
	# Completo: ambient now plays in Minimarket Street main loop too.
	check("ambient_main_loop", na.ambient.playing and g.district == 1 and g.wave_mode)
	check("ambient_loop_flag", na.ambient.stream.loop)
	await wait_frames(180) # 2.5 s fade-in at fixed 60 fps
	check("fade_in_to_base", absf(na.ambient.volume_db - (-13.0)) < 0.6)
	# Dogs 5 via real special-round entry: alarm + intensity up.
	var info: Dictionary = g.start_special_round(5)
	check("dogs5_alarm", info.phase == "dogs" and na.dog_count == 1 and na.dog.playing)
	check("dogs_intensity", absf(na.intensity_db() - (-11.0)) < 0.01 and na.last_phase == "dogs")
	# Mixed 20+ / boss 22 phases come from endless director (bloque7
	# gameplay); night_audio must answer them, not stay silent.
	na._last_event_msec = -10000
	na.on_round_started("mixed")
	check("mixed_alarm", na.dog_count == 2 and na.dog.playing and na.last_phase == "mixed")
	na._last_event_msec = -10000
	na.on_round_started("boss")
	check("boss_sting", na.boss_count == 1 and na.boss.playing)
	check("boss_intensity", absf(na.intensity_db() - (-10.5)) < 0.01)
	# Cleared: swell back to calm.
	na.on_round_cleared()
	await wait_frames(70)
	print("B8_NIGHT cleared_db=", na.ambient.volume_db, " base=", na.intensity_db())
	check("cleared_swell", absf(na.intensity_db() - (-13.0)) < 0.01 \
		and absf(na.ambient.volume_db - (-13.0)) < 0.6)
	# Active round reset, no alarm.
	na.on_round_started("active")
	check("active_no_alarm", na.dog_count == 2 and na.boss_count == 1)
	# Real shot ducks -2 and recovers.
	g.intro_playing = false
	g.health = g.max_health()
	g.fire_cd = 0.0
	var ducks0: int = na.duck_count
	g.fire()
	var m := await min_db_over(na, 20)
	check("shot_duck", na.duck_count > ducks0 and m <= -14.6)
	await wait_frames(60)
	# Hurt ducks harder (-3).
	ducks0 = na.duck_count
	g.hurt_player(10, g.player.position + Vector3.FORWARD)
	m = await min_db_over(na, 20)
	check("hurt_duck", na.duck_count > ducks0 and m <= -15.6)
	await wait_frames(60)
	# Grenade blast ducks hardest (-5) via real throw -> fx.blast.
	g.grenades = 2
	ducks0 = na.duck_count
	g.throw_grenade()
	m = await min_db_over(na, 70)
	check("blast_duck", na.duck_count > ducks0 and m <= -17.6)
	await wait_frames(70)
	# Down sinks music, revive restores (endless hooks).
	g.health = 5
	g.hurt_player(10, g.player.position + Vector3.FORWARD)
	m = await min_db_over(na, 30)
	check("down_dip", g.health == 0 and m <= -20.4)
	na.on_player_revived()
	await wait_frames(70)
	check("revived_restore", absf(na.ambient.volume_db - (-13.0)) < 0.6)
	# Menu/pause gate fades out + stops, back in plays.
	na.set_ambient_enabled(false)
	await wait_frames(60)
	check("ambient_off", not na.ambient.playing)
	na.set_ambient_enabled(true)
	await wait_frames(90)
	check("ambient_on", na.ambient.playing and absf(na.ambient.volume_db - (-13.0)) < 0.6)
	print("B8_NIGHT RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
