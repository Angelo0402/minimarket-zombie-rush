extends SceneTree
## Use an isolated Godot user data directory. First run with -- --write,
## then without that flag to verify the real title restores persisted settings.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	await process_frame
	var t = current_scene
	check(t.play.text == "PLAY" and t.multiplayer_button.text == "MULTIPLAYER" and t.settings_button.text == "SETTINGS", "title labels")
	check(t.play.position.y < t.multiplayer_button.position.y and t.multiplayer_button.position.y < t.settings_button.position.y, "title order")
	t.settings_button.pressed.emit()
	await process_frame
	var panel = t.settings
	check(panel.tabs.get_tab_title(0) == "Controls" and panel.tabs.get_tab_title(1) == "Audio" and panel.tabs.get_tab_title(2) == "Graphics", "category labels")
	if "--write" in OS.get_cmdline_user_args():
		panel.slider.value = 1.8
		panel.invert_horizontal.button_pressed = true
		panel.tabs.current_tab = 1
		await process_frame
		check(panel.music_slider.is_visible_in_tree() and not panel.slider.is_visible_in_tree(), "category visibility")
		panel.music_slider.value = 0.25
		panel.tabs.current_tab = 2
		panel.resolution.select(1)
		panel.resolution.item_selected.emit(1)
	check(is_equal_approx(panel.slider.value, 1.8) and panel.invert_horizontal.button_pressed, "controls persisted")
	check(is_equal_approx(panel.music_slider.value, 0.25) and is_equal_approx(t.music.volume_db, linear_to_db(0.25)), "audio persisted and applied")
	check(panel.resolution.selected == 1 and is_equal_approx(root.scaling_3d_scale, 0.75), "3D resolution persisted and applied")
	panel.back_button.pressed.emit()
	await process_frame
	check(t.settings_button.has_focus() and t.play.visible, "back restores menu focus")
	if "--write" in OS.get_cmdline_user_args():
		t.play.pressed.emit()
		await scene_changed
		var g = current_scene
		check(is_equal_approx(root.scaling_3d_scale, 0.75), "game inherits 3D scale")
		var frames := 0
		while g.intro_playing and frames < 1000:
			await process_frame
			frames += 1
		check(g.scene_file_path == "res://open_world.tscn" and g.district == 1 and is_instance_valid(g.night_hud) and g.night_hud.is_visible_in_tree() and not g.mobile_combat_hud.is_visible_in_tree(), "solo still enters D1 with HUD")
		g.pause_panel.toggle_pause()
		g.pause_panel.open_settings()
		await process_frame
		var pause_settings = g.pause_panel.settings_panel
		check(paused and pause_settings.is_visible_in_tree() and pause_settings.resolution.selected == 1, "pause sees same settings")
		pause_settings.back_button.pressed.emit()
		check(paused and not pause_settings.visible, "Back returns to pause without resuming")
		g.pause_panel.toggle_pause()
	else:
		t.multiplayer_button.pressed.emit()
		await scene_changed
		check(current_scene.scene_file_path == "res://coop/coop_lobby.tscn", "multiplayer enters existing lobby")
	print("SETTINGS_QA failures=", failures)
	quit(0 if failures.is_empty() else 1)
