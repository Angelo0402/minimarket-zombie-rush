extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game:=load("res://main.tscn").instantiate() as Node
	root.add_child(game)
	var panel=game.pause_panel
	game.wave=2
	game.health=73
	panel.start_button.pressed.emit()
	assert(paused and panel.scrim.visible)
	panel.report_button.pressed.emit()
	for i in range(30):
		if not panel.capture_busy:
			break
		await process_frame
	assert(paused and panel.scrim.visible and panel.copy_report.visible)
	var archive:=ZIPReader.new()
	assert(archive.open(panel.report_path)==OK)
	var data:Dictionary=JSON.parse_string(archive.read_file("diagnostico.json").get_string_from_utf8())
	assert(data.wave==2 and data.health==73 and data.has("fps_before_pause"))
	assert(data.has_screenshot==(DisplayServer.get_name()!="headless"))
	if data.has_screenshot:
		var img:=Image.new()
		assert(img.load_png_from_buffer(archive.read_file("partida.png"))==OK)
		assert(img.get_width()>100 and img.get_height()>100)
	archive.close()
	panel.resume_button.pressed.emit()
	assert(not paused)
	game.health=62
	panel.start_button.pressed.emit()
	panel.report_button.pressed.emit()
	for i in range(30):
		if not panel.capture_busy:
			break
		await process_frame
	assert(paused and not panel.capture_busy)
	panel.resume_button.pressed.emit()
	game.free()
	await process_frame
	var relaunched:=load("res://main.tscn").instantiate() as Node
	root.add_child(relaunched)
	var second=relaunched.pause_panel
	second.start_button.pressed.emit()
	assert(second.copy_report.visible)
	assert(JSON.parse_string(second.report_json).health==62)
	assert(second.preview_button.visible==(DisplayServer.get_name()!="headless"))
	if DisplayServer.get_name()=="headless":
		second.copy_report.pressed.emit()
		assert(second.report_note.text.contains("Health: 62"))
	second.resume_button.pressed.emit()
	print("PASS Reportar fallo through pause menu: ",data)
	quit()
