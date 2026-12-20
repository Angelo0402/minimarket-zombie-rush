extends SceneTree
const Settings=preload("res://menu/control_settings.gd")

func _initialize()->void:
	call_deferred("run")

func has_forbidden_control(n:Node)->bool:
	if n.name=="QuickCamera": return true
	if n is BaseButton and "text" in n:
		if n.text in ["Top-Down","Over-the-Shoulder","Camera","CAMERA","Lower overhead angle (48°)"]: return true
	for child in n.get_children():
		if has_forbidden_control(child): return true
	return false

func run()->void:
	if Settings.save_value("top_down",true)!=OK:
		quit(2)
		return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await process_frame
	await process_frame
	var title=current_scene
	title.settings_button.pressed.emit()
	var title_ok:bool=title.settings.visible and not has_forbidden_control(title)
	title.settings.back_button.pressed.emit()
	title.play.pressed.emit()
	await process_frame
	await process_frame
	var game=current_scene
	var back:=InputEventJoypadButton.new()
	back.button_index=JOY_BUTTON_BACK
	back.pressed=true
	root.push_input(back)
	var gameplay_ok:bool=game.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and not game.has_method("set_camera_mode") and not has_forbidden_control(game.pause_panel)
	var math_ok:bool=game.movement_world(Vector2(0,-1)).length()>0.95
	if not title_ok or not gameplay_ok or not math_ok:
		push_error("title=%s gameplay=%s movement=%s" % [title_ok,gameplay_ok,math_ok])
		quit(1)
		return
	game.free()
	await process_frame
	print("PASS: Title Settings -> Play, old Top-Down save ignored, perspective shoulder, no selector/quick toggle/gamepad toggle, movement active")
	quit()
