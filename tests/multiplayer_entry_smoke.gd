extends SceneTree
## MULTIPLAYER (LAN) entry smoke: title button -> LAN panel idle
## (host/join IP-code, BACK, no quit, no auto-host) -> BACK -> title PLAY intact (solo
## untouched). Also gates export preset 931 + INTERNET permission.
## Optional arg: frame output dir for visual check.
var fails: Array[String] = []
var dir := ""

func check(name: String, cond: bool) -> void:
	print("MPENTRY ", name, "=", cond)
	if not cond:
		fails.append(name)

func shot(name: String) -> void:
	if dir != "" and DisplayServer.get_name() != "headless":
		var img := root.get_texture().get_image()
		if img != null:
			img.save_png(dir.path_join(name))

func _initialize() -> void:
	root.size = Vector2i(1560, 720)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
		DirAccess.make_dir_recursive_absolute(dir)
	call_deferred("run")

func run() -> void:
	# Preset gate: 931 + INTERNET, side-by-side PRUEBA package.
	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	check("preset_931", preset.contains("version/code=931"))
	check("preset_internet", preset.contains("permissions/internet=true"))
	check("preset_network_state", preset.contains("permissions/access_network_state=true"))
	check("preset_prueba_pkg", preset.contains("com.angelo.minimarketzombierush.prueba"))

	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	for i in range(12):
		await process_frame
	shot("1_title.png")
	check("play_intact", is_instance_valid(title.play) and title.play.text == "PLAY" and not title.play.disabled)
	check("multiplayer_button", is_instance_valid(title.multiplayer_button) and title.multiplayer_button.text == "MULTIPLAYER (LAN)")
	check("settings_intact", is_instance_valid(title.settings_button) and title.settings_button.text == "SETTINGS")

	title.multiplayer_button.pressed.emit()
	var lobby: Node = null
	for i in range(240):
		if is_instance_valid(current_scene) and current_scene != title and current_scene.get("from_menu") == true:
			lobby = current_scene
			break
		await process_frame
	for i in range(12):
		await process_frame
	shot("2_lobby.png")
	check("lobby_opened", is_instance_valid(lobby))
	if is_instance_valid(lobby):
		check("lobby_idle_no_autohost", lobby.mode == "idle" and lobby.role == "menu")
		check("lobby_panel", is_instance_valid(lobby.panel) and is_instance_valid(lobby.host_btn) and is_instance_valid(lobby.join_btn) and is_instance_valid(lobby.join_edit))
		check("lobby_phase", lobby.session.seats.is_empty())
		check("lobby_back", is_instance_valid(lobby.back_button) and lobby.back_button.text == "BACK")
		check("lobby_note_honest", is_instance_valid(lobby.note_label) and lobby.note_label.text.contains("aun no activo"))
		check("lobby_no_quit", not lobby.finished)
		lobby.back_button.pressed.emit()
		var back_title: Node = null
		for i in range(240):
			if is_instance_valid(current_scene) and current_scene != lobby and current_scene.get("multiplayer_button") != null:
				back_title = current_scene
				break
			await process_frame
		for i in range(12):
			await process_frame
		shot("3_back_title.png")
		check("back_to_title", is_instance_valid(back_title))
		if is_instance_valid(back_title):
			check("solo_play_after_back", is_instance_valid(back_title.play) and not back_title.play.disabled)
			check("peer_cleared", back_title.multiplayer.multiplayer_peer == null)
	print("MULTIPLAYER ENTRY RESULT ", "PASS" if fails.is_empty() else "FAIL %s" % str(fails))
	quit(0 if fails.is_empty() else 1)
