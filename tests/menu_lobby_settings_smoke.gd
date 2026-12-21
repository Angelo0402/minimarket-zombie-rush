extends SceneTree
## Menu/lobby/settings polish smoke (PRUEBA): Play/Settings/Multiplayer
## menu guards + focus wrap, complete settings (sound Master bus, quality
## render scale, reset defaults), lobby FIND MATCH/HOST choice, wardrobe
## preview, READY toggle + wardrobe lock, BACK returns to menu.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/menu_lobby_settings_smoke.gd
const Settings := preload("res://menu/control_settings.gd")
var fails: Array[String] = []
var saved_settings: PackedByteArray
var had_settings := false
var saved_look: PackedByteArray
var had_look := false

func check(n: String, c: bool) -> void:
	print("MENU ", n, "=", c)
	if not c:
		fails.append(n)

func _backup(path: String) -> PackedByteArray:
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_bytes(path)
	return PackedByteArray()

func _restore(path: String, had: bool, bytes: PackedByteArray) -> void:
	if had:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_buffer(bytes)
			f.close()
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	had_settings = FileAccess.file_exists(Settings.SETTINGS_PATH)
	saved_settings = _backup(Settings.SETTINGS_PATH)
	had_look = FileAccess.file_exists("user://coop_look.cfg")
	saved_look = _backup("user://coop_look.cfg")
	# Settings storage: defaults, clamps, quality snap, reset.
	check("reset_ok", Settings.reset_defaults() == OK)
	var file := Settings.read()
	check("defaults", Settings.read_sensitivity(file) == 1.0 and Settings.read_music_volume(file) == 0.7 and Settings.read_sound_volume(file) == 1.0 and Settings.read_render_scale(file) == 1.0)
	Settings.save_value("sound_volume", 7.5)
	Settings.save_value("render_scale", 0.8)
	file = Settings.read()
	check("clamp_sound", Settings.read_sound_volume(file) == 1.0)
	check("snap_quality", is_equal_approx(Settings.read_render_scale(file), 0.85))
	Settings.reset_defaults()
	# Title menu.
	var title: Node = load("res://menu/title.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame
	check("menu_buttons", title.play != null and title.settings_button != null and title.multiplayer_button != null)
	check("focus_wrap", title.play.focus_neighbor_top == title.multiplayer_button.get_path() and title.multiplayer_button.focus_neighbor_bottom == title.play.get_path())
	check("status_label", title.status_label != null)
	title.settings_button.pressed.emit()
	await process_frame
	check("settings_open", title.settings_wrap.visible and not title.play.visible and not title.feedback.visible)
	check("settings_categories", title.settings.section_headers == ["CONTROLS", "AUDIO", "DISPLAY", "DEFAULTS"])
	var panel = title.settings
	panel.sound_slider.value = 0.5
	await process_frame
	var master := AudioServer.get_bus_index("Master")
	check("sound_applies_master", absf(AudioServer.get_bus_volume_db(master) - linear_to_db(0.5)) < 0.01 and Settings.read_sound_volume(Settings.read()) == 0.5)
	panel.cycle_quality()
	await process_frame
	check("quality_cycles_low", is_equal_approx(Settings.read_render_scale(Settings.read()), 0.7) and is_equal_approx(root.scaling_3d_scale, 0.7))
	panel.reset_button.pressed.emit()
	await process_frame
	check("reset_restores", Settings.read_sound_volume(Settings.read()) == 1.0 and is_equal_approx(root.scaling_3d_scale, 1.0) and absf(AudioServer.get_bus_volume_db(master)) < 0.01)
	panel.back_button.pressed.emit()
	await process_frame
	check("settings_back", not title.settings_wrap.visible and title.play.visible and title.feedback.visible)
	# Multiplayer -> lobby choice (nothing auto-hosts).
	title.multiplayer_button.pressed.emit()
	var lobby: Node = null
	for f in range(60):
		await process_frame
		if is_instance_valid(current_scene) and current_scene != title and current_scene.has_method("_toggle_ready"):
			lobby = current_scene
			break
	check("lobby_opened", lobby != null)
	if lobby != null:
		await process_frame
		check("choice_visible", lobby.role == "menu" and lobby.find_button.visible and lobby.host_button.visible)
		check("choice_explained", lobby.find_button.text.contains("Join an open lobby") and lobby.host_button.text.contains("Create your lobby"))
		check("choice_equal_size", lobby.find_button.size == lobby.host_button.size and lobby.find_button.size.y >= 90)
		check("title_clear_of_choice", not lobby.title_label.get_global_rect().intersects(lobby.find_button.get_global_rect()) and not lobby.status_label.get_global_rect().intersects(lobby.host_button.get_global_rect()))
		check("ready_hidden_unseated", not lobby.ready_button.visible)
		check("preview_avatar", is_instance_valid(lobby.preview_avatar))
		var preset_before: int = lobby.my_preset
		lobby._cycle_look(0, 1)
		await process_frame
		check("wardrobe_preview_cycles", lobby.my_preset == posmod(preset_before + 1, 5) and lobby.preview_key == "%s/%d" % [lobby.my_character, lobby.my_preset])
		lobby.host_button.pressed.emit()
		await process_frame
		check("host_seated", lobby.role == "host" and lobby.session.seats.size() == 1 and not lobby.find_button.visible)
		check("ready_visible_seated", lobby.ready_button.visible)
		check("seat_line_you", lobby.slot_labels[0].text.contains("YOU"))
		check("slot_state_not_ready", lobby.slot_state_labels[0].text == "NOT READY" and lobby.slot_state_labels[1].text == "WAITING")
		check("lobby_title_status", lobby.title_label.text == "CO-OP LOBBY" and lobby.status_label.text.contains("Hosting"))
		check("timer_clock", lobby.timer_label.text.contains("1:00") or lobby.timer_label.text.contains("0:59"))
		lobby.ready_button.pressed.emit()
		await process_frame
		check("ready_on_locks_wardrobe", bool(lobby.session.seats[0]["ready"]) and lobby.wardrobe_buttons[0].disabled)
		check("slot_state_ready", lobby.slot_state_labels[0].text == "READY ✓" and lobby.ready_button.button_pressed)
		lobby.ready_button.pressed.emit()
		await process_frame
		check("ready_off_unlocks", not bool(lobby.session.seats[0]["ready"]) and not lobby.wardrobe_buttons[0].disabled)
		lobby.back_button.pressed.emit()
		var back_title := false
		for f in range(60):
			await process_frame
			if is_instance_valid(current_scene) and current_scene != lobby and current_scene.has_method("open_multiplayer"):
				back_title = true
				break
		check("back_to_menu", back_title)
	_restore(Settings.SETTINGS_PATH, had_settings, saved_settings)
	_restore("user://coop_look.cfg", had_look, saved_look)
	Settings.apply_saved(root)
	print("MENU RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
