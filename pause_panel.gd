extends CanvasLayer

signal paused
const SettingsPanel=preload("res://menu/settings_panel.gd")
const WardrobePanel=preload("res://wardrobe/wardrobe_panel.gd")
var pause_items:VBoxContainer
var settings_button:Button
var settings_panel
var wardrobe_panel
var wardrobe_button:Button
var wardrobe_touch:=-1
var wardrobe_mouse_until:=0
var start_button: Button
var hud_touch_buttons:Dictionary={}
var menu_button:Button
var leave_prompt:VBoxContainer
var stay_button:Button
var leave_button:Button
var resume_button: Button
var fps_toggle: CheckButton
var overlay: Label
var scrim: ColorRect
var report_button: Button
var copy_report: Button
var report_note: Label
var preview_button: Button
var preview_card: ColorRect
var preview_image: TextureRect
var report_json:=""
var report_path:=""
var capture_busy:=false
var pause_fps:=0
const REPORT_DIR="user://reports"
const REPORT_MAX_BYTES=16*1024*1024
var fps_enabled:=false
var elapsed:=0.0

func _ready() -> void:
	layer=9
	process_mode=Node.PROCESS_MODE_ALWAYS
	var ui:=Control.new()
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ui)
	start_button=Button.new()
	start_button.name="PauseStart"
	start_button.text="START"
	start_button.tooltip_text="Pause the game"
	start_button.focus_mode=Control.FOCUS_NONE
	start_button.add_theme_font_size_override("font_size",23)
	start_button.offset_left=30.0
	start_button.offset_right=143.0
	start_button.offset_top=105.0
	start_button.offset_bottom=160.0
	ui.add_child(start_button)
	start_button.pressed.connect(toggle_pause)
	overlay=Label.new()
	overlay.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_theme_font_size_override("font_size",24)
	overlay.add_theme_color_override("font_outline_color",Color("#142133"))
	overlay.add_theme_constant_override("outline_size",8)
	overlay.anchor_left=1.0
	overlay.anchor_right=1.0
	overlay.offset_left=-320.0
	overlay.offset_right=-161.0
	overlay.offset_top=102.0
	overlay.hide()
	ui.add_child(overlay)
	scrim=ColorRect.new()
	scrim.color=Color(0.04,0.075,0.16,0.88)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(scrim)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.add_child(center)
	var card:=PanelContainer.new()
	card.custom_minimum_size=Vector2(412,195)
	center.add_child(card)
	var margin:=MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,24)
	card.add_child(margin)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",14)
	margin.add_child(stack)
	pause_items=stack
	var title:=Label.new()
	title.text="PAUSED"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",27)
	stack.add_child(title)
	resume_button=Button.new()
	resume_button.text="Resume"
	resume_button.custom_minimum_size.y=52
	resume_button.add_theme_font_size_override("font_size",23)
	if get_parent().has_method("is_open_world_run") and get_parent().is_open_world_run():
		var row:=HBoxContainer.new()
		stack.add_child(row)
		row.add_child(resume_button)
		resume_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		menu_button=Button.new()
		menu_button.text="Back to Main Menu"
		menu_button.custom_minimum_size.y=52
		row.add_child(menu_button)
		menu_button.pressed.connect(show_leave_prompt)
		leave_prompt=VBoxContainer.new()
		leave_prompt.add_theme_constant_override("separation",16)
		margin.add_child(leave_prompt)
		var warning:=Label.new()
		warning.text="Leave this run? Current round progress will be lost."
		warning.custom_minimum_size.x=320
		warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		leave_prompt.add_child(warning)
		stay_button=Button.new()
		stay_button.text="Cancel"
		stay_button.custom_minimum_size.y=52
		leave_prompt.add_child(stay_button)
		stay_button.pressed.connect(cancel_leave)
		leave_button=Button.new()
		leave_button.text="Leave Run"
		leave_button.custom_minimum_size.y=52
		leave_prompt.add_child(leave_button)
		leave_button.pressed.connect(confirm_leave)
		leave_prompt.hide()
	else:
		stack.add_child(resume_button)
	resume_button.pressed.connect(toggle_pause)
	settings_button=Button.new()
	settings_button.text="Settings"
	settings_button.custom_minimum_size.y=52
	settings_button.add_theme_font_size_override("font_size",23)
	stack.add_child(settings_button)
	settings_button.pressed.connect(open_settings)
	wardrobe_button=Button.new()
	wardrobe_button.text="Wardrobe"
	wardrobe_button.custom_minimum_size.y=52
	wardrobe_button.add_theme_font_size_override("font_size",23)
	stack.add_child(wardrobe_button)
	wardrobe_button.pressed.connect(open_wardrobe)
	var credit_label:=Label.new()
	credit_label.text="Weapon models: 00amza (CC BY 4.0)\nCar models: Comrade1280 (CC BY 4.0)"
	credit_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	credit_label.add_theme_font_size_override("font_size",15)
	stack.add_child(credit_label)
	if OS.is_debug_build():
		fps_toggle=CheckButton.new()
		fps_toggle.text="Show FPS (Debug)"
		fps_toggle.custom_minimum_size.y=49
		fps_toggle.add_theme_font_size_override("font_size",22)
		stack.add_child(fps_toggle)
		fps_toggle.toggled.connect(set_fps)
		report_button=Button.new()
		report_button.text="Report a Bug"
		report_button.custom_minimum_size.y=50
		report_button.pressed.connect(save_report)
		stack.add_child(report_button)
		copy_report=Button.new()
		copy_report.text="Copy Diagnostics"
		copy_report.custom_minimum_size.y=45
		copy_report.pressed.connect(copy_diagnostics)
		stack.add_child(copy_report)
		copy_report.hide()
		preview_button=Button.new()
		preview_button.text="View Saved Screenshot"
		preview_button.custom_minimum_size.y=45
		preview_button.pressed.connect(func(): preview_card.show())
		stack.add_child(preview_button)
		preview_button.hide()
		preview_card=ColorRect.new()
		preview_card.color=Color("#101729")
		preview_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scrim.add_child(preview_card)
		preview_image=TextureRect.new()
		preview_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		preview_image.offset_top=58.0
		preview_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		preview_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview_card.add_child(preview_image)
		var close_preview:=Button.new()
		close_preview.text="Back to Pause Menu"
		close_preview.position=Vector2(24,10)
		close_preview.pressed.connect(preview_card.hide)
		preview_card.add_child(close_preview)
		preview_card.hide()
		report_note=Label.new()
		report_note.text="Save a screenshot and game diagnostics. Nothing is sent."
		report_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		report_note.custom_minimum_size.x=330
		stack.add_child(report_note)
		restore_report()
	settings_panel=SettingsPanel.new()
	margin.add_child(settings_panel)
	settings_panel.back_requested.connect(close_settings)
	settings_panel.hide()
	wardrobe_panel=WardrobePanel.new()
	margin.add_child(wardrobe_panel)
	wardrobe_panel.back_requested.connect(close_wardrobe)
	wardrobe_panel.hide()
	scrim.hide()

func show_leave_prompt()->void:
	if not get_tree().paused: return
	pause_items.hide()
	leave_prompt.show()
	stay_button.grab_focus()

func cancel_leave()->void:
	leave_prompt.hide()
	pause_items.show()
	menu_button.grab_focus()

func confirm_leave()->void:
	var tree:=get_tree()
	if not tree.paused or not leave_prompt.is_visible_in_tree(): return
	# Validate the destination before discarding run state. Do not touch wardrobe/settings.
	var title:=load("res://menu/title.tscn") as PackedScene
	if title==null: return
	var err:=tree.change_scene_to_packed(title)
	if err!=OK: return
	for key in [&"run_checkpoint",&"restore_checkpoint",&"riverfront_aid_claimed",&"riverfront_route_phase",&"play_intro"]:
		if tree.has_meta(key): tree.remove_meta(key)
	tree.paused=false

func open_settings()->void:
	pause_items.hide()
	settings_panel.open(get_parent())

func close_settings()->void:
	settings_panel.hide()
	pause_items.show()
	settings_button.grab_focus()

func open_wardrobe()->void:
	if not get_tree().paused:
		return
	pause_items.hide()
	wardrobe_panel.open_wardrobe(get_parent())

func close_wardrobe()->void:
	wardrobe_panel.dismiss()
	pause_items.show()
	wardrobe_button.grab_focus()

func hud_button_at(position:Vector2)->Button:
	if not visible or get_tree().paused:
		return null
	for button:Button in [start_button]:
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(position):
			return button
	return null

func handle_game_hud_pointer(event:InputEvent)->bool:
	if event is InputEventScreenDrag:
		return hud_touch_buttons.has(event.index)
	if not event is InputEventScreenTouch:
		return false
	# Claim the screen index on press. Only its own release can activate the
	# same control; it never becomes a movement/aim/fire finger in the game.
	if not event.pressed or event.canceled:
		if not hud_touch_buttons.has(event.index):
			return false
		var captured:Button=hud_touch_buttons[event.index]
		hud_touch_buttons.erase(event.index)
		if not event.canceled and captured==hud_button_at(event.position):
			captured.pressed.emit()
		return true
	if hud_touch_buttons.has(event.index):
		return true
	var button:=hud_button_at(event.position)
	if not is_instance_valid(button):
		return false
	hud_touch_buttons[event.index]=button
	return true

func _input(event: InputEvent) -> void:
	var g:=get_parent()
	if g.has_method("tower_floor_id") and is_instance_valid(g.tower_lift) and (g.tower_lift.selecting or g.tower_lift.riding):
		hud_touch_buttons.clear()
		return # Elevator owns modal input including Escape; don't toggle pause.
	if event is InputEventScreenTouch and get_tree().paused:
		if event.pressed and wardrobe_button.is_visible_in_tree() and wardrobe_button.get_global_rect().has_point(event.position):
			wardrobe_touch=event.index
			wardrobe_mouse_until=Time.get_ticks_msec()+450
			get_viewport().set_input_as_handled()
			return
		elif event.index==wardrobe_touch and (not event.pressed or event.canceled):
			wardrobe_touch=-1
			wardrobe_mouse_until=Time.get_ticks_msec()+450
			get_viewport().set_input_as_handled()
			if not event.canceled and wardrobe_button.is_visible_in_tree() and wardrobe_button.get_global_rect().has_point(event.position):
				open_wardrobe()
			return
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec()<wardrobe_mouse_until:
		get_viewport().set_input_as_handled()
		return
	if handle_game_hud_pointer(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION and is_instance_valid(hud_button_at(event.position)):
		# Never trigger the same control again via touch-to-mouse emulation.
		get_viewport().set_input_as_handled()
		return
	var key_start:bool=event is InputEventKey and (event.physical_keycode==KEY_ESCAPE or event.physical_keycode==KEY_PAUSE) and not event.echo
	var pad_start:bool=event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START
	if (key_start or pad_start) and event.is_pressed():
		get_viewport().set_input_as_handled()
		toggle_pause()

func toggle_pause() -> void:
	var g:=get_parent()
	if g.has_method("tower_floor_id") and is_instance_valid(g.tower_lift) and (g.tower_lift.selecting or g.tower_lift.riding):return
	if capture_busy:
		return
	if is_instance_valid(leave_prompt) and leave_prompt.visible:
		cancel_leave()
		return
	if is_instance_valid(preview_card) and preview_card.visible:
		preview_card.hide()
		return
	if is_instance_valid(wardrobe_panel) and wardrobe_panel.visible:
		close_wardrobe()
		return
	if is_instance_valid(settings_panel) and settings_panel.visible:
		close_settings()
		return
	var pause:=not get_tree().paused
	scrim.visible=pause
	start_button.visible=not pause
	overlay.visible=fps_enabled and not pause
	if pause:
		pause_fps=Engine.get_frames_per_second()
		paused.emit()
		resume_button.grab_focus()
	get_tree().paused=pause
	if not pause:
		set_fps(fps_enabled)

func set_fps(value: bool) -> void:
	fps_enabled=value and OS.is_debug_build()
	overlay.visible=fps_enabled and not get_tree().paused
	if overlay.visible:
		overlay.text="%d FPS" % Engine.get_frames_per_second()

func _process(dt: float) -> void:
	if overlay.visible:
		elapsed+=dt
		if elapsed>=0.25:
			elapsed=0.0
			overlay.text="%d FPS" % Engine.get_frames_per_second()


func copy_diagnostics() -> void:
	if report_json.is_empty():
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(report_json)
		if DisplayServer.clipboard_get()==report_json:
			report_note.text="Diagnostics copied. You can paste them into chat."
			return
	report_note.text="Could not copy. Take a screenshot of the details below.\n"+diagnostic_summary(report_json)

func diagnostic_summary(json: String) -> String:
	var data: Variant=JSON.parse_string(json)
	if not data is Dictionary:
		return ""
	return "FPS: %s | District: %s | Wave: %s\nHealth: %s | Ammo: %s | Zombies: %s" % [
		data.get("fps_before_pause","?"),data.get("district","?"),data.get("wave","?"),
		data.get("health","?"),data.get("ammo","?"),data.get("enemies_remaining","?")
	]

func restore_report() -> void:
	var saved:=REPORT_DIR+"/ultimo.zip"
	var file:=FileAccess.open(saved,FileAccess.READ)
	if file==null or file.get_length()>REPORT_MAX_BYTES:
		return
	file.close()
	var archive:=ZIPReader.new()
	if archive.open(saved)!=OK:
		return
	var entry:=archive.read_file("diagnostico.json")
	if entry.is_empty() or entry.size()>2048:
		archive.close()
		return
	var json:=entry.get_string_from_utf8()
	var data: Variant=JSON.parse_string(json)
	if not data is Dictionary or not data.has("wave"):
		archive.close()
		return
	var png:=PackedByteArray()
	if data.get("has_screenshot",false):
		png=archive.read_file("partida.png")
	archive.close()
	report_path=saved
	show_saved_report(json,png)

func save_report() -> void:
	if not OS.is_debug_build() or not get_tree().paused or capture_busy:
		return
	var game:=get_parent()
	var viewport:=get_viewport()
	var data: Dictionary={
		"fps_before_pause":pause_fps,
		"district":game.district,
		"wave":game.wave,
		"health":game.health,
		"ammo":game.ammo,
		"rifle_equipped":game.using_rifle,
		"enemies_remaining":game.wave_actors.size(),
		"alarm_active":game.alarm_left>0.0,
		"viewport_width":int(viewport.get_visible_rect().size.x),
		"viewport_height":int(viewport.get_visible_rect().size.y)
	}
	capture_busy=true
	var png:=PackedByteArray()
	if DisplayServer.get_name()!="headless":
		scrim.hide()
		# Allow a frame with the menu hidden to reach the renderer while paused.
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image:=viewport.get_texture().get_image()
		scrim.show()
		if image!=null and not image.is_empty():
			png=image.save_png_to_buffer()
	data["has_screenshot"]=not png.is_empty()
	var json:=JSON.stringify(data,"  ")
	var result:=write_report(json,png)
	capture_busy=false
	if result!=OK:
		report_note.text="Could not save the report. Try again."
		return
	show_saved_report(json,png)

func show_saved_report(json:String,png:PackedByteArray) -> void:
	report_json=json
	copy_report.show()
	preview_button.hide()
	preview_image.texture=null
	if not png.is_empty() and png.size()<=REPORT_MAX_BYTES:
		var preview:=Image.new()
		if preview.load_png_from_buffer(png)==OK and preview.get_width()<=8192 and preview.get_height()<=4096:
			preview_image.texture=ImageTexture.create_from_image(preview)
			preview_button.show()
	report_note.text="Report saved in-game. Nothing was sent." if preview_button.visible else "Diagnostics saved without a screenshot. Nothing was sent."

func write_report(json:String,png:PackedByteArray) -> Error:
	var result:=DirAccess.make_dir_recursive_absolute(REPORT_DIR)
	if result!=OK:
		return result
	# Keep only the latest user-requested report, and replace after a successful write.
	var archive:=ZIPPacker.new()
	var pending:=REPORT_DIR+"/ultimo.tmp"
	result=archive.open(pending)
	if result!=OK:
		return result
	result=archive.start_file("diagnostico.json")
	if result==OK:
		result=archive.write_file(json.to_utf8_buffer())
		if result==OK:
			result=archive.close_file()
	if result==OK and not png.is_empty():
		result=archive.start_file("partida.png")
		if result==OK:
			result=archive.write_file(png)
			if result==OK:
				result=archive.close_file()
	var close_result:=archive.close()
	if result==OK:
		result=close_result
	if result!=OK:
		DirAccess.remove_absolute(pending)
		return result
	report_path=REPORT_DIR+"/ultimo.zip"
	result=DirAccess.rename_absolute(pending,report_path)
	if result!=OK:
		DirAccess.remove_absolute(pending)
	return result
