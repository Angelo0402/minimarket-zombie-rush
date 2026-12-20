extends SceneTree
## Bloque8 real gameplay capture: title menu (ENDLESS button visible) ->
## press ENDLESS -> endless ROUND 1 street shoulder, move + shoot ->
## director ROUND 5 hellhounds in fog -> dogs close in, shoot, near dog
## dies with ember pop. Real entries only (button/hurt/fire/hit path).
## xvfb-run godot --path . --script res://tests/bloque8_endless_capture.gd -- <outdir>
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/b8_%03d.png" % [dir, frame_no])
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
	for i in range(18):
		await process_frame; shot()
	var menu_ok: bool = is_instance_valid(title.endless_button) and title.endless_button.text == "ENDLESS"
	title.endless_button.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene != title and current_scene.get("district") == 1:
			g = current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("BLOQUE8 CAPTURE FAIL launch"); quit(1); return
	for i in range(20): await process_frame
	var auto_ok: bool = g.endless_mode and g.endless_round == 1
	Engine.time_scale = 0.55
	g.set_camera_mode(false) # shoulder third-person
	g.player.position = Vector3(0.0, 0, 12.4)
	g.yaw = PI; g.pitch = -0.10; g.move_camera()
	var shots := 0
	# ROUND 1 endless: strafe the street, zombies coming, 2 shots.
	for i in range(44):
		var t := float(i) / 44.0
		g.player.position = Vector3(lerpf(0.0, -1.0, t), 0, lerpf(12.4, 13.0, t))
		g.yaw = PI + sin(t * 5.0) * 0.14
		g.move_camera()
		g.health = 100
		if i == 20 or i == 34:
			g.fire_cd = 0.0; g.fire(); shots += 1
		await process_frame; shot()
	# Director hellhound round 5: fog + alarm, dogs approach from far.
	var info: Dictionary = g.begin_endless_round(5)
	var fog_peak := 0.0
	for i in range(56):
		var t := float(i) / 56.0
		g.player.position = Vector3(lerpf(-1.0, 0.4, t), 0, lerpf(13.0, 12.6, t))
		g.yaw = PI + sin(t * 5.0) * 0.16
		g.move_camera()
		g.health = 100
		fog_peak = maxf(fog_peak, g.fog_level)
		if i == 30 or i == 44:
			g.fire_cd = 0.0; g.fire(); shots += 1
		await process_frame; shot()
	var dogs_seen := 0
	for a in g.wave_actors:
		if is_instance_valid(a) and a.get_meta("kind", "") == "dog": dogs_seen += 1
	# Near hellhound dies through real hit path -> ember pop (2 dmg close).
	g.health = 100
	var ember_ok := false
	if not g.wave_actors.is_empty():
		var dog: Node3D = g.wave_actors[0]
		dog.position = g.player.position + Vector3(0.4, 0, -1.5)
		g.yaw = PI; g.move_camera()
		for i in range(3):
			await process_frame; shot()
		g.health = 100 # isolate ember damage from dog bites
		g.hit_wave_enemy(dog, dog.position + Vector3.UP * 0.4, 99, Vector3(0, 0, 1))
		ember_ok = dog.get_meta("ember_popped", false) and g.health == 98
		for i in range(20):
			g.health = maxi(g.health, 98)
			g.move_camera()
			await process_frame; shot()
	Engine.time_scale = 1.0
	print("BLOQUE8 CAPTURE menu=", menu_ok, " auto_r1=", auto_ok, " info=", info,
		" dogs_seen=", dogs_seen, " fog_peak=", fog_peak, " ember=", ember_ok,
		" hp=", g.health, " shots=", shots, " frames=", frame_no)
	var ok: bool = menu_ok and auto_ok and info.get("phase", "") == "dogs" and dogs_seen >= 2 \
		and fog_peak > 0.4 and ember_ok and shots == 4 and frame_no >= 130
	print("BLOQUE8 CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
