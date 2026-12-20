extends SceneTree
## Bloque8 smoke: menu ENDLESS button -> real main scene endless round 1,
## director hellhound rounds 5/10/15 (only dogs, fog/alarm), ember pop
## 2 near / 0 far once. PLAY campaign entry untouched (meta cleared).
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("B8 ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	root.size = Vector2i(1560, 720)
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	for i in range(12): await process_frame
	check("play_intact", is_instance_valid(title.play) and title.play.text == "PLAY")
	check("endless_button", is_instance_valid(title.endless_button) and title.endless_button.text == "ENDLESS" and not title.endless_button.disabled)
	check("multiplayer_intact", is_instance_valid(title.multiplayer_button) and title.multiplayer_button.text == "MULTIPLAYER (LAN)")
	check("settings_intact", is_instance_valid(title.settings_button) and title.settings_button.text == "SETTINGS")
	# Button order in menu: PLAY, ENDLESS, MULTIPLAYER, SETTINGS.
	var labels: Array = []
	for c in title.items.get_children():
		if c is Button: labels.append(c.text)
	check("menu_order", labels == ["PLAY", "ENDLESS", "MULTIPLAYER (LAN)", "SETTINGS"])
	# Press ENDLESS -> main scene starts endless round 1 by itself.
	title.endless_button.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene != title and current_scene.get("district") == 1:
			g = current_scene; break
		await process_frame
	check("endless_scene_opened", is_instance_valid(g))
	if not is_instance_valid(g):
		print("BLOQUE8 SMOKE FAIL ", fails); quit(1); return
	for i in range(30): await process_frame
	check("endless_auto_round1", g.endless_mode and g.endless_round == 1 and g.wave_actors.size() >= 3 and is_instance_valid(g.companion))
	check("endless_no_intro", not g.intro_playing)
	g.set_process(false)
	g.player.position = Vector3(0, 0, 10.8)
	g.yaw = PI; g.pitch = -0.08; g.move_camera()
	# Hellhound rounds via director: 5/10/15 only dogs, fog+alarm phase.
	for r in [5, 10, 15]:
		var info: Dictionary = g.begin_endless_round(r)
		var all_dogs: bool = g.wave_actors.size() >= 3
		for a in g.wave_actors: all_dogs = all_dogs and a.get_meta("kind") == "dog"
		var queue_dogs: bool = true
		for k in g.wave_queue: queue_dogs = queue_dogs and k == "dog"
		check("hellhounds_r%d" % r, info.phase == "dogs" and g.special_phase == "dogs" and all_dogs and queue_dogs and g.alarm_car >= 0)
	# Ember pop: far dog death = 0 damage; near dog death = exactly 2, once.
	g.health = 100
	var far_dog: Node3D = g.wave_actors[0]
	far_dog.position = g.player.position + Vector3(0, 0, -8.0)
	g.hit_wave_enemy(far_dog, far_dog.position + Vector3.UP * 0.4, 99, Vector3(0, 0, 1))
	check("ember_far_zero", g.health == 100 and far_dog.get_meta("ember_popped", false))
	var near_dog: Node3D = g.wave_actors[0]
	near_dog.position = g.player.position + Vector3(0, 0, -1.2)
	g.hit_wave_enemy(near_dog, near_dog.position + Vector3.UP * 0.4, 99, Vector3(0, 0, 1))
	check("ember_near_two", g.health == 98 and near_dog.get_meta("ember_popped", false))
	g.hit_wave_enemy(near_dog, near_dog.position + Vector3.UP * 0.4, 99, Vector3(0, 0, 1))
	check("ember_once_only", g.health == 98)
	# PLAY clears the endless meta (campaign untouched).
	remove_meta("endless_run")
	var t2: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(t2)
	for i in range(6): await process_frame
	set_meta("endless_run", true)
	t2.start_run()
	check("play_clears_endless_meta", not has_meta("endless_run"))
	print("BLOQUE8 SMOKE ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
	quit(0 if fails.is_empty() else 1)
