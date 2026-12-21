extends Control
## Main menu (PRUEBA v930 base): PLAY / SETTINGS / MULTIPLAYER over the
## baked cover art. Buttons are invisible hit areas aligned to the art,
## with a visible cyan focus/hover frame so gamepad + touch both read.
## One busy guard for every exit: double-taps never double-start, and a
## failed scene change re-enables the menu with a status line (no freeze).

const SettingsPanel=preload("res://menu/settings_panel.gd")
const ControlSettings=preload("res://menu/control_settings.gd")
const Feedback=preload("res://coop/feedback_button.gd")
var items:Array[Button]=[]
var settings
var settings_wrap:PanelContainer
var settings_button:Button
var play:Button
var multiplayer_button:Button
var music:AudioStreamPlayer
var feedback:CanvasLayer
var status_label:Label
var busy:=false

func _ready()->void:
	ControlSettings.apply_saved(get_viewport())
	var background:=ColorRect.new()
	background.color=Color("#050914")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var still:=TextureRect.new()
	still.texture=load("res://menu/zombie_rush_menu.jpg") as Texture2D
	still.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	still.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(still)
	still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	play=menu_button("PLAY",0.552,0.685)
	play.pressed.connect(start_run)
	settings_button=menu_button("SETTINGS",0.700,0.825)
	settings_button.pressed.connect(open_settings)
	multiplayer_button=menu_button("MULTIPLAYER",0.845,0.965)
	multiplayer_button.pressed.connect(open_multiplayer)
	# Gamepad/keyboard: vertical wrap PLAY -> SETTINGS -> MULTIPLAYER -> PLAY.
	play.focus_neighbor_bottom=settings_button.get_path()
	settings_button.focus_neighbor_top=play.get_path()
	settings_button.focus_neighbor_bottom=multiplayer_button.get_path()
	multiplayer_button.focus_neighbor_top=settings_button.get_path()
	multiplayer_button.focus_neighbor_bottom=play.get_path()
	play.focus_neighbor_top=multiplayer_button.get_path()
	settings_wrap=PanelContainer.new()
	var panel_style:=StyleBoxFlat.new()
	panel_style.bg_color=Color(0.02,0.04,0.10,0.94)
	panel_style.border_color=Color("#22d3ee")
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(22)
	panel_style.set_content_margin_all(28)
	settings_wrap.add_theme_stylebox_override("panel",panel_style)
	add_child(settings_wrap)
	settings_wrap.anchor_left=0.035
	settings_wrap.anchor_top=0.06
	settings_wrap.anchor_right=0.50
	settings_wrap.anchor_bottom=0.96
	settings=SettingsPanel.new()
	settings_wrap.add_child(settings)
	settings.back_requested.connect(close_settings)
	settings.music_volume_changed.connect(set_music_volume)
	settings_wrap.hide()
	feedback=Feedback.new()
	feedback.scope="main_menu"
	feedback.phase="menu"
	add_child(feedback)
	var feedback_style:=StyleBoxFlat.new()
	feedback_style.bg_color=Color(0.02,0.04,0.10,0.88)
	feedback_style.border_color=Color("#22d3ee")
	feedback_style.set_border_width_all(2)
	feedback_style.set_corner_radius_all(14)
	feedback.button.add_theme_stylebox_override("normal",feedback_style)
	feedback.button.add_theme_color_override("font_color",Color.WHITE)
	status_label=Label.new()
	status_label.name="MenuStatus"
	status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size",24)
	status_label.add_theme_color_override("font_color",Color("#ffcd72"))
	status_label.add_theme_color_override("font_outline_color",Color.BLACK)
	status_label.add_theme_constant_override("outline_size",6)
	status_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var status_style:=StyleBoxFlat.new()
	status_style.bg_color=Color(0.02,0.04,0.10,0.86)
	status_style.border_color=Color("#33507e")
	status_style.set_border_width_all(2)
	status_style.set_corner_radius_all(12)
	status_style.set_content_margin_all(10)
	status_label.add_theme_stylebox_override("normal",status_style)
	status_label.visible=false
	status_label.anchor_left=0.36
	status_label.anchor_right=0.98
	status_label.anchor_top=0.905
	status_label.anchor_bottom=0.975
	add_child(status_label)
	var version_label:=Label.new()
	version_label.text="PRUEBA v930"
	version_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	version_label.add_theme_font_size_override("font_size",20)
	version_label.add_theme_color_override("font_color",Color(1,1,1,0.65))
	version_label.add_theme_color_override("font_outline_color",Color.BLACK)
	version_label.add_theme_constant_override("outline_size",5)
	version_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	version_label.anchor_left=0.80
	version_label.anchor_right=0.985
	version_label.anchor_top=0.015
	version_label.anchor_bottom=0.075
	add_child(version_label)
	start_music()
	play.grab_focus()

func menu_button(label_text:String, top:float, bottom:float)->Button:
	var b:=Button.new()
	b.name="Menu"+label_text.capitalize().replace(" ","")
	b.text=""
	b.tooltip_text=label_text
	b.anchor_left=0.042
	b.anchor_right=0.330
	b.anchor_top=top
	b.anchor_bottom=bottom
	b.focus_mode=Control.FOCUS_ALL
	var empty:=StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal",empty)
	var hover:=StyleBoxFlat.new()
	hover.bg_color=Color(0.13,0.83,0.93,0.14)
	hover.border_color=Color("#22d3ee")
	hover.set_border_width_all(4)
	hover.set_corner_radius_all(18)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("focus",hover)
	var pressed:=hover.duplicate() as StyleBoxFlat
	pressed.bg_color=Color(1,0.85,0.1,0.28)
	pressed.border_color=Color("#ffcd72")
	b.add_theme_stylebox_override("pressed",pressed)
	b.mouse_entered.connect(func()->void:
		if not busy and b.visible:
			b.grab_focus())
	add_child(b)
	items.append(b)
	return b

func start_music()->void:
	music=AudioStreamPlayer.new()
	var stream=load("res://audio/menu_music.wav")
	if stream==null:
		return
	if stream is AudioStreamWAV:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=int(stream.get_length()*stream.mix_rate)
	music.stream=stream
	music.bus="Master"
	add_child(music)
	set_music_volume(ControlSettings.read_music_volume(ControlSettings.read()))
	music.play()

func set_music_volume(value:float)->void:
	if is_instance_valid(music):
		music.volume_db=-60.0 if value<=0.001 else linear_to_db(clampf(value,0.0,1.0))

func set_menu_visible(value:bool)->void:
	for b in items:
		b.visible=value

func set_busy(value:bool)->void:
	busy=value
	for b in items:
		b.disabled=value

func set_status(text:String)->void:
	if is_instance_valid(status_label):
		status_label.text=text
		status_label.visible=text!=""

func open_settings()->void:
	if busy:
		return
	set_status("")
	set_menu_visible(false)
	feedback.visible=false
	settings_wrap.show()
	settings.open()

func close_settings()->void:
	settings.hide()
	settings_wrap.hide()
	set_menu_visible(true)
	feedback.visible=true
	settings_button.grab_focus()

func _unhandled_input(event:InputEvent)->void:
	if is_instance_valid(settings_wrap) and settings_wrap.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_settings()

func open_multiplayer()->void:
	if busy:
		return
	set_busy(true)
	set_status("Opening co-op lobby...")
	get_tree().set_meta("coop_from_menu",true)
	var err:=get_tree().change_scene_to_file("res://coop/coop_lobby.tscn")
	if err!=OK:
		get_tree().remove_meta("coop_from_menu")
		set_busy(false)
		set_status("Multiplayer unavailable - try again")
		multiplayer_button.grab_focus()
		push_error("Multiplayer lobby failed to open: %d" % err)

func start_run()->void:
	if busy:
		return
	set_busy(true)
	set_status("Loading...")
	get_tree().remove_meta("run_checkpoint")
	get_tree().remove_meta(&"riverfront_aid_claimed")
	get_tree().remove_meta(&"riverfront_route_phase")
	get_tree().set_meta("play_intro",true)
	var err:=get_tree().change_scene_to_file("res://main.tscn")
	if err!=OK:
		get_tree().remove_meta("play_intro")
		set_busy(false)
		set_status("Could not start - try again")
		play.grab_focus()
		push_error("Play failed to start: %d" % err)
