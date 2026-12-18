extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	g.wave_mode=false
	root.add_child(g)
	await process_frame
	var panel:CanvasLayer=g.pause_panel
	var was_hidden:bool=not panel.overlay.visible
	var start:=InputEventJoypadButton.new()
	start.pressed=true
	start.button_index=JOY_BUTTON_START
	g.stick=Vector2.ONE
	panel._input(start)
	var frozen:float=g.tick
	await create_timer(0.06,true).timeout
	var was_paused:bool=paused and panel.scrim.visible and g.tick==frozen and g.stick==Vector2.ZERO
	panel.fps_toggle.button_pressed=true
	panel.resume_button.pressed.emit()
	var is_shown:bool=not paused and not panel.scrim.visible and panel.overlay.visible and panel.overlay.text.ends_with(" FPS")
	panel.start_button.pressed.emit()
	panel.fps_toggle.button_pressed=false
	panel.resume_button.pressed.emit()
	var turned_off:bool=not paused and not panel.overlay.visible
	print("PASS: START pauses gameplay; pause-menu toggle shows/hides real FPS on resume" if was_hidden and was_paused and is_shown and turned_off else "FAIL: FPS pause controls")
	quit(0 if was_hidden and was_paused and is_shown and turned_off else 1)
