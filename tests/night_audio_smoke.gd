extends SceneTree
## Bloque7 Feel: night_audio wired (dog alarm 5/10/15, boss sting 11 +
## rooftop, ambient loop night district, duck per shot, event dip, 1s gate).
## Clips 100% original procedural (tools/make_bloque6_audio.py), $0.
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("NIGHT_AUDIO ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	# Campaign/minimarket scene: node + streams ready, ambient gated off,
	# dog/boss alarms still fire from the real special-round entry.
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	await process_frame
	var na: Node = g.night_audio
	check("node", is_instance_valid(na))
	if not is_instance_valid(na):
		print("NIGHT_AUDIO RESULT FAIL ", fails); quit(1); return
	check("streams", na.ambient.stream != null and na.dog.stream != null and na.boss.stream != null)
	check("lengths", absf(na.ambient.stream.get_length() - 32.0) < 0.2 \
		and absf(na.dog.stream.get_length() - 4.2) < 0.2 \
		and absf(na.boss.stream.get_length() - 4.5) < 0.2)
	check("bus_world_sfx", na.ambient.bus == &"World SFX" and na.dog.bus == &"World SFX" and na.boss.bus == &"World SFX")
	check("ambient_gated_campaign", not na.ambient.playing and not g.night_district)
	var info: Dictionary = g.start_special_round(5)
	check("dogs5_alarm", info.phase == "dogs" and na.dog_count == 1 and na.dog.playing)
	# 1 s event gate: an immediate second event is the same event.
	var binfo: Dictionary = g.start_special_round(11)
	check("gate_1s", binfo.phase == "boss" and na.boss_count == 0)
	na._last_event_msec = -10000 # real rounds are minutes apart
	na.on_round_started("boss")
	check("boss11_sting", na.boss_count == 1 and na.boss.playing)
	na._last_event_msec = -10000
	na.on_round_started("active")
	check("active_noop", na.dog_count == 1 and na.boss_count == 1)
	g.queue_free()
	await process_frame
	# Night District scene: ambient loop + rain playing, real shot ducks
	# the music, event dip owns the volume until it recovers.
	var n = (load("res://levels/night_district.tscn") as PackedScene).instantiate()
	root.add_child(n)
	current_scene = n
	for i in range(900):
		if is_instance_valid(n.get("night_audio")) and not n.intro_playing:
			break
		await process_frame
	var na2: Node = n.night_audio
	check("night_node", is_instance_valid(na2) and n.night_district)
	if not is_instance_valid(na2):
		print("NIGHT_AUDIO RESULT FAIL ", fails); quit(1); return
	check("ambient_playing_loop", na2.ambient.playing and na2.ambient.stream.loop)
	check("ambient_db", absf(na2.ambient.volume_db - (-13.0)) < 0.6)
	check("rain_coexists", is_instance_valid(n.rain_duck) and n.rain_duck.player.playing)
	n.health = n.max_health()
	n.fire_cd = 0.0
	n.fire()
	var min_db: float = na2.ambient.volume_db
	for i in range(30):
		await process_frame
		min_db = minf(min_db, na2.ambient.volume_db)
	check("shot_ducks_ambient", na2.duck_count >= 1 and min_db <= -14.6)
	for i in range(90):
		await process_frame
		if absf(na2.ambient.volume_db - (-13.0)) < 0.6:
			break
	check("duck_recovers", absf(na2.ambient.volume_db - (-13.0)) < 0.6)
	na2._last_event_msec = -10000
	na2.play_dog_alarm()
	min_db = na2.ambient.volume_db
	for i in range(30):
		await process_frame
		min_db = minf(min_db, na2.ambient.volume_db)
	check("event_dip", na2.dog_count == 1 and min_db <= -18.4)
	var ducks_before: int = na2.duck_count
	na2.duck() # event dip owns volume: shot duck must not raise it
	check("dip_owns_volume", na2.duck_count == ducks_before and na2.ambient.volume_db <= -18.4)
	print("NIGHT_AUDIO RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
