extends SceneTree
## Bloque7 real gameplay capture: title PLAY -> district street shoulder,
## ENDLESS round 4 -> clear -> director break -> ROUND 5 hounds auto-called
## (fog+alarm) -> player DOWN crawl -> companion revive circle -> REVIVED
## half health -> fire again. Real entries only (start_endless/hurt/fire).
## godot --path . --script res://tests/bloque7_endless_capture.gd -- <outdir>
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/b7_%03d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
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
			g = current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("BLOQUE7 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health = 100
	Engine.time_scale = 0.55
	g.set_camera_mode(false) # shoulder third-person
	g.player.position = Vector3(0.0, 0, 12.4)
	g.yaw = PI; g.pitch = -0.10; g.move_camera()
	# ENDLESS round 4 (normal), companion at side.
	var info: Dictionary = g.start_endless(4)
	var shots := 0
	for i in range(42):
		var t := float(i) / 42.0
		g.player.position = Vector3(lerpf(0.0, -1.0, t), 0, lerpf(12.4, 13.0, t))
		g.yaw = PI + sin(t * 5.0) * 0.14
		g.move_camera()
		g.health = 100
		if i == 20 or i == 34:
			g.fire_cd = 0.0; g.fire(); shots += 1
		await process_frame; shot()
	# Clear round 4 through real hit path -> director break -> dogs auto.
	g.wave_queue.clear()
	var actors: Array = g.wave_actors.duplicate()
	for a in actors:
		g.hit_wave_enemy(a, a.position + Vector3.UP * 0.5, 99, Vector3(0, 0, 1))
	var break_seen: bool = g.wave_delay > 0.0
	Engine.time_scale = 2.2 # break passes, still real director timer
	for i in range(70):
		g.health = 100
		g.move_camera()
		await process_frame; shot()
		if g.special_round == 5: break
	Engine.time_scale = 0.55
	var dogs_seen := 0
	var fog_peak := 0.0
	for i in range(48):
		var t := float(i) / 48.0
		g.player.position = Vector3(lerpf(-1.0, 0.4, t), 0, lerpf(13.0, 12.6, t))
		g.yaw = PI + sin(t * 5.0) * 0.16
		g.move_camera()
		g.health = 100
		fog_peak = maxf(fog_peak, g.fog_level)
		if i == 26 or i == 40:
			g.fire_cd = 0.0; g.fire(); shots += 1
		await process_frame; shot()
	for a in g.wave_actors:
		if is_instance_valid(a) and a.get_meta("kind", "") == "dog": dogs_seen += 1
	# DOWN: real hurt path, crawl slowly, companion comes + revive circle.
	g.health = 25
	g.hurt_player(99, g.player.position + Vector3(0, 0, 2))
	var down_seen: bool = g.player_downed
	var ring_seen := false
	var crawl_from: Vector3 = g.player.position
	for i in range(110):
		if g.player_downed:
			g.player.position += Vector3(-0.006, 0, 0.004) # crawl pace
			g.yaw = PI + sin(float(i) * 0.2) * 0.10
		g.move_camera()
		if is_instance_valid(g.revive_ring) and g.revive_ring.visible: ring_seen = true
		await process_frame; shot()
		if down_seen and not g.player_downed and i > 12: break
	var crawled: float = g.player.position.distance_to(crawl_from)
	var revived: bool = down_seen and not g.player_downed and g.health == g.max_health() / 2
	# Back up: fire again at half health.
	for i in range(26):
		var t := float(i) / 26.0
		g.player.position = Vector3(lerpf(0.4, 1.1, t), 0, lerpf(12.6, 12.2, t))
		g.yaw = PI + sin(t * 4.0) * 0.12
		g.move_camera()
		g.health = maxi(g.health, g.max_health() / 2)
		if i == 14:
			g.fire_cd = 0.0; g.fire(); shots += 1
		await process_frame; shot()
	Engine.time_scale = 1.0
	print("BLOQUE7 CAPTURE info=", info, " break=", break_seen, " dogs_round=", g.endless_round, " dogs_seen=", dogs_seen, " fog_peak=", fog_peak, " down=", down_seen, " ring=", ring_seen, " crawled=", crawled, " revived=", revived, " hp=", g.health, " shots=", shots, " frames=", frame_no)
	var ok: bool = info.get("phase", "") == "active" and break_seen and dogs_seen >= 2 and fog_peak > 0.4 and down_seen and ring_seen and revived and shots == 5 and frame_no >= 130
	print("BLOQUE7 CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
