extends SceneTree
## Bloque7 unificada5 real gameplay capture: title PLAY -> district1
## shoulder, decimated CC0 props on the sidewalk, ROUND 5 hounds in fog
## (dog alarm audio), ROUND 11 boss (sting audio), real fire (duck).
## godot --path . --script res://tests/bloque7_unificada5_capture.gd -- <outdir>
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/b7_%03d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0:
		dir = out[0]
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title.play.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("BLOQUE7 CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.health = g.max_health()
	Engine.time_scale = 0.45
	g.set_camera_mode(true) # top-down deleted: must stay shoulder
	var shoulder: bool = g.top_down == false
	var na: Node = g.night_audio
	# Sidewalk props (decimated opt) -> street.
	g.player.position = Vector3(0.0, 0, 7.6)
	g.yaw = PI - 0.25
	g.pitch = -0.12
	g.move_camera()
	for i in range(40):
		var t := float(i) / 40.0
		g.player.position = Vector3(lerpf(0.0, -1.6, t), 0, lerpf(7.6, 12.0, t))
		g.yaw = lerpf(PI - 0.25, PI + 0.2, t)
		g.move_camera()
		g.health = g.max_health()
		await process_frame
		shot()
	# ROUND 5: hounds + fog + alarm + dog audio.
	g.player.position = Vector3(0.0, 0, 12.4)
	g.yaw = PI
	g.pitch = -0.10
	g.move_camera()
	var info: Dictionary = g.start_special_round(5)
	var fog_peak := 0.0
	var shots := 0
	for i in range(70):
		var t := float(i) / 70.0
		g.player.position = Vector3(lerpf(0.0, -1.2, t), 0, lerpf(12.4, 13.0, t))
		g.yaw = PI + sin(t * 5.0) * 0.16
		g.move_camera()
		g.health = g.max_health()
		fog_peak = maxf(fog_peak, g.fog_level)
		if i == 42 or i == 56:
			g.fire_cd = 0.0
			g.fire()
			shots += 1
		await process_frame
		shot()
	var dogs_seen := 0
	for a in g.wave_actors:
		if is_instance_valid(a) and a.get_meta("kind", "") == "dog":
			dogs_seen += 1
	# ROUND 11: boss + adds + sting.
	g.player.position = Vector3(0.0, 0, 12.2)
	g.yaw = PI
	g.pitch = -0.06
	g.move_camera()
	var binfo: Dictionary = g.start_special_round(11)
	var boss_seen := false
	for i in range(70):
		var t := float(i) / 70.0
		g.player.position = Vector3(lerpf(0.0, 1.0, t), 0, lerpf(12.2, 11.7, t))
		g.yaw = PI + sin(t * 4.0) * 0.12
		g.move_camera()
		g.health = g.max_health()
		for a in g.wave_actors:
			if is_instance_valid(a) and a.get_meta("kind", "") == "boss":
				boss_seen = true
		if i == 28 or i == 44 or i == 60:
			g.fire_cd = 0.0
			g.fire()
			shots += 1
		await process_frame
		shot()
	Engine.time_scale = 1.0
	var props: Node = g.get_node_or_null("Cc0Props")
	var prop_count: int = props.get_child_count() if props else 0
	print("BLOQUE7 CAPTURE dogs=", info.get("phase", ""), " boss=", binfo.get("phase", ""),
		" dogs_seen=", dogs_seen, " boss_seen=", boss_seen, " fog_peak=", fog_peak,
		" shots=", shots, " frames=", frame_no, " props=", prop_count,
		" shoulder=", shoulder, " ambient=", na.ambient.playing,
		" dog_count=", na.dog_count, " boss_count=", na.boss_count)
	var ok: bool = shoulder and info.get("phase", "") == "dogs" and binfo.get("phase", "") == "boss" \
		and dogs_seen >= 3 and boss_seen and fog_peak > 0.5 and shots == 5 \
		and frame_no >= 170 and prop_count >= 16 and na.dog_count == 1 and na.boss_count == 1
	print("BLOQUE7 CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
