extends SceneTree
## QA integracion ambiente/luz/HUD/lobby UI (Angelo 2026-12-21, PRUEBA).
## Character/modelo/esqueleto = Dot, Muse no lo toca: esta captura solo
## prueba encuadre limpio de escenas reales co-op lobby -> district 1
## interior (shelves, coolers, OPEN/door, luz) con HUD visible, caminando
## por el pasillo central para que el prop naranja del endcap no tape al
## hero. Falla si: lobby UI no visible, HUD no visible, camara dentro de
## un solido, un map_box cruza el segmento camara->torso del hero
## (oclusión), o no hay actores en partida.
## Run: xvfb-run -a godot --display-driver x11 --rendering-driver opengl3 \
##   --path . --fixed-fps 60 --resolution 960x444 \
##   --script res://tests/human2_photo_capture.gd -- /abs/out_dir
var dir := "/tmp"
var frame_no := 0
var fails: Array[String] = []

func check(n: String, c: bool) -> void:
	print("H2CAPTURE ", n, "=", c)
	if not c:
		fails.append(n)

func shot() -> void:
	root.get_texture().get_image().save_png("%s/h2_%03d.png" % [dir, frame_no])
	frame_no += 1

func _initialize() -> void:
	root.size = Vector2i(960, 444)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")

func run() -> void:
	# --- Lobby real: UI (FIND MATCH/HOST/wardrobe) visible en frame. ---
	set_meta("coop_from_menu", true)
	var lobby: Node = (load("res://coop/coop_lobby.tscn") as PackedScene).instantiate()
	root.add_child(lobby)
	current_scene = lobby
	lobby.session.set_look(1, "hero_a", 0)
	lobby.my_character = "hero_a"
	lobby.my_preset = 0
	lobby._refresh()
	for i in range(30):
		await process_frame
		if i % 2 == 0: shot()
	check("lobby_ui_find_host_visible",
		lobby.find_button.is_visible_in_tree() and lobby.host_button.is_visible_in_tree())
	check("lobby_ui_wardrobe_visible",
		lobby.wardrobe_buttons.size() > 0
		and (lobby.wardrobe_buttons[0] as Control).is_visible_in_tree())
	check("lobby_status_visible", lobby.status_label.is_visible_in_tree())

	# --- Partida real: ambiente/luz/HUD, pasillo central limpio. ---
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g: Node = current_scene
	for i in range(40):
		await process_frame
	g.health = 100
	# x=-0.3 (no 1.15): el endcap naranja queda al fondo izquierdo y no
	# tapa al hero; shelves izquierda, coolers derecha, puerta al frente.
	g.player.position = Vector3(-0.3, 0, -1.6)
	g.yaw = PI - 0.04
	g.pitch = -0.05
	g.move_camera()
	check("hud_visible", g.mobile_combat_hud.is_visible_in_tree())
	var occluded := 0
	var cam_in_solid := 0
	g.stick = Vector2(0, -0.45)
	for i in range(105):
		await process_frame
		if i % 3 == 0:
			shot()
			var cam_pos: Vector3 = g.camera.global_position
			var torso: Vector3 = g.player.global_position + Vector3.UP * 0.85
			for wall in g.map_boxes:
				var aabb := wall as AABB
				if aabb.grow(-0.02).has_point(cam_pos):
					cam_in_solid += 1
				# Segmento corto antes del torso: un solido ahi = prop
				# tapando al hero (el propio suelo/techo no cruzan).
				var hit = aabb.intersects_segment(cam_pos, torso)
				if hit != null and (hit as Vector3).distance_to(torso) > 0.25:
					occluded += 1
					break
	g.stick = Vector2.ZERO
	for i in range(18):
		await process_frame
		if i % 3 == 0: shot()
	check("camera_not_in_solid", cam_in_solid == 0)
	check("hero_not_occluded_by_prop", occluded == 0)
	check("hero_visible", g.player.visible)
	check("match_actors_present", g.wave_actors.size() > 0)
	check("frames_captured", frame_no > 50)
	print("H2CAPTURE frames=", frame_no, " actors=", g.wave_actors.size(),
		" player_pos=", g.player.position, " occluded_shots=", occluded)
	print("H2CAPTURE RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
