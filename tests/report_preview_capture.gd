extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await create_timer(0.75).timeout
	var panel:CanvasLayer=game.pause_panel
	var e:=InputEventJoypadButton.new()
	e.pressed=true
	e.button_index=JOY_BUTTON_START
	panel._input(e)
	panel.report_button.pressed.emit()
	await create_timer(0.45,true).timeout
	await RenderingServer.frame_post_draw
	var output:=OS.get_environment("MINIMARKET_CAPTURE_FILE")
	var screen:=root.get_texture().get_image()
	var ok:bool=not output.is_empty() and screen!=null and not screen.is_empty() and screen.save_png(output)==OK and not panel.report_json.is_empty()
	print("REPORT PREVIEW CAPTURE ",ok)
	quit(0 if ok else 1)
