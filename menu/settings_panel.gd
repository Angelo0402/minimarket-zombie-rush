extends VBoxContainer
## Shared settings panel: main menu (title.gd) and pause (pause_panel.gd)
## use this one panel, so a setting fixed here is fixed in both places.
## Header + scrollable rows + fixed BACK: fits short landscape screens.

const Settings=preload("res://menu/control_settings.gd")
signal back_requested
signal music_volume_changed(value:float)

var game:Node
var rows:VBoxContainer
var sensitivity:Label
var slider:HSlider
var invert_horizontal:CheckButton
var invert_vertical:CheckButton
var music_label:Label
var music_slider:HSlider
var sound_label:Label
var sound_slider:HSlider
var quality_button:Button
var reset_button:Button
var save_error:Label
var back_button:Button
var section_headers:Array[String]=[]
var current_rows:VBoxContainer

func _ready()->void:
	add_theme_constant_override("separation",8)
	custom_minimum_size.x=460
	add_label(self,"SETTINGS",40,Color("#ffcd72"))
	add_label(self,"Changes save right away.",19,Color("#9fb4d8"))
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	rows=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",12)
	scroll.add_child(rows)
	# One panel per category (CONTROLS / AUDIO / DISPLAY / DEFAULTS) so
	# the player can scan by group; same shared panel in menu and pause.
	var controls:=add_section("CONTROLS","Camera and aiming")
	sensitivity=add_label(controls,"",23,Color("#fafff1"))
	slider=add_slider(0.25,3.0,0.05)
	slider.value_changed.connect(update_sensitivity)
	invert_horizontal=add_invert("Invert horizontal look","invert_look_x")
	invert_vertical=add_invert("Invert vertical look","invert_look_y")
	var audio:=add_section("AUDIO","Music and game sound")
	music_label=add_label(audio,"",23,Color("#fafff1"))
	music_slider=add_slider(0.0,1.0,0.05)
	music_slider.value_changed.connect(update_music_volume)
	sound_label=add_label(audio,"",23,Color("#fafff1"))
	sound_slider=add_slider(0.0,1.0,0.05)
	sound_slider.value_changed.connect(update_sound_volume)
	var display:=add_section("DISPLAY","Quality and performance")
	quality_button=make_button(display,"",23)
	quality_button.custom_minimum_size.y=52
	quality_button.pressed.connect(cycle_quality)
	add_label(display,"Lower quality = smoother on weaker phones.",18,Color("#9fb4d8"))
	var defaults:=add_section("DEFAULTS","Start over")
	reset_button=make_button(defaults,"RESET DEFAULTS",21)
	reset_button.custom_minimum_size.y=48
	reset_button.pressed.connect(reset_defaults)
	add_label(defaults,"Resets every category above.",18,Color("#9fb4d8"))
	save_error=add_label(self,"Could not save settings.",20,Color("#ffa5a0"))
	save_error.hide()
	back_button=make_button(self,"BACK",24)
	back_button.custom_minimum_size.y=54
	back_button.pressed.connect(func(): back_requested.emit())
	sync_from_disk()

func add_section(text:String,subtitle:String)->VBoxContainer:
	section_headers.append(text)
	var panel:=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.04,0.07,0.15,0.92)
	style.border_color=Color("#33507e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",style)
	rows.add_child(panel)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	panel.add_child(box)
	current_rows=box
	var header:=add_label(box,text,24,Color("#22d3ee"))
	header.add_theme_constant_override("outline_size",4)
	add_label(box,subtitle,17,Color("#9fb4d8"))
	var rule:=HSeparator.new()
	box.add_child(rule)
	return box

func add_label(parent:Container,text:String,points:int,tint:Color)->Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_outline_color",Color("#151a2c"))
	l.add_theme_constant_override("outline_size",6)
	parent.add_child(l)
	return l

func make_button(parent:Container,text:String,points:int)->Button:
	var b:=Button.new()
	b.text=text
	b.add_theme_font_size_override("font_size",points)
	b.add_theme_color_override("font_color",Color.WHITE)
	b.add_theme_color_override("font_hover_color",Color("#ffcd72"))
	b.add_theme_color_override("font_focus_color",Color("#ffcd72"))
	var normal:=StyleBoxFlat.new()
	normal.bg_color=Color(0.06,0.10,0.20,0.92)
	normal.border_color=Color("#33507e")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.set_content_margin_all(10)
	b.add_theme_stylebox_override("normal",normal)
	var focus:=normal.duplicate() as StyleBoxFlat
	focus.bg_color=Color(0.10,0.18,0.32,0.96)
	focus.border_color=Color("#22d3ee")
	focus.set_border_width_all(3)
	b.add_theme_stylebox_override("hover",focus)
	b.add_theme_stylebox_override("focus",focus)
	var pressed:=focus.duplicate() as StyleBoxFlat
	pressed.bg_color=Color(0.30,0.22,0.05,0.96)
	pressed.border_color=Color("#ffcd72")
	b.add_theme_stylebox_override("pressed",pressed)
	parent.add_child(b)
	return b

func add_slider(lo:float,hi:float,step:float)->HSlider:
	var s:=HSlider.new()
	s.min_value=lo
	s.max_value=hi
	s.step=step
	s.custom_minimum_size.y=44
	current_rows.add_child(s)
	return s

func add_invert(text:String,key:String)->CheckButton:
	var b:=CheckButton.new()
	b.text=text
	b.custom_minimum_size.y=44
	b.add_theme_font_size_override("font_size",22)
	b.add_theme_color_override("font_color",Color("#fafff1"))
	b.add_theme_color_override("font_hover_color",Color("#ffcd72"))
	b.add_theme_color_override("font_focus_color",Color("#ffcd72"))
	current_rows.add_child(b)
	b.toggled.connect(update_invert.bind(key))
	return b

func open(active_game:Node=null)->void:
	game=active_game
	save_error.hide()
	sync_from_disk()
	show()
	slider.grab_focus()

func sync_from_disk()->void:
	var file:=Settings.read()
	var value:=Settings.read_sensitivity(file)
	slider.set_value_no_signal(value)
	sensitivity.text="Camera sensitivity  %.2fx" % value
	var music_value:=Settings.read_music_volume(file)
	music_slider.set_value_no_signal(music_value)
	music_label.text="Music volume  %d%%" % roundi(music_value*100.0)
	var sound_value:=Settings.read_sound_volume(file)
	sound_slider.set_value_no_signal(sound_value)
	sound_label.text="Sound volume  %d%%" % roundi(sound_value*100.0)
	_sync_quality_label(Settings.read_render_scale(file))
	invert_horizontal.set_pressed_no_signal(Settings.read_invert(file,"invert_look_x"))
	invert_vertical.set_pressed_no_signal(Settings.read_invert(file,"invert_look_y"))

func _sync_quality_label(value:float)->void:
	quality_button.text="Quality: %s  (tap to change)" % Settings.RENDER_SCALE_LABELS[Settings.render_scale_index(value)]

func _save_or_show_error(key:String,value:Variant)->bool:
	if Settings.save_value(key,value)!=OK:
		sync_from_disk()
		save_error.show()
		return false
	save_error.hide()
	return true

func update_sensitivity(value:float)->void:
	if not _save_or_show_error("look_sensitivity",value):
		return
	sensitivity.text="Camera sensitivity  %.2fx" % value
	if is_instance_valid(game) and game.has_method("set_look_sensitivity"):
		game.call("set_look_sensitivity",value)

func update_invert(enabled:bool,key:String)->void:
	if not _save_or_show_error(key,enabled):
		return
	if is_instance_valid(game) and key in game:
		game.set(key,enabled)

func update_music_volume(value:float)->void:
	if not _save_or_show_error("music_volume",value):
		return
	music_label.text="Music volume  %d%%" % roundi(value*100.0)
	music_volume_changed.emit(value)

func update_sound_volume(value:float)->void:
	if not _save_or_show_error("sound_volume",value):
		return
	sound_label.text="Sound volume  %d%%" % roundi(value*100.0)
	Settings.apply_sound_volume(value)

func cycle_quality()->void:
	var next_index:=(Settings.render_scale_index(Settings.read_render_scale(Settings.read()))+1)%Settings.RENDER_SCALES.size()
	var value:=float(Settings.RENDER_SCALES[next_index])
	if not _save_or_show_error("render_scale",value):
		return
	_sync_quality_label(value)
	Settings.apply_render_scale(get_viewport(),value)

func reset_defaults()->void:
	if Settings.reset_defaults()!=OK:
		save_error.show()
		return
	save_error.hide()
	sync_from_disk()
	Settings.apply_saved(get_viewport())
	music_volume_changed.emit(Settings.DEFAULT_MUSIC_VOLUME)
	if is_instance_valid(game):
		if game.has_method("set_look_sensitivity"):
			game.call("set_look_sensitivity",Settings.DEFAULT_SENSITIVITY)
		if "invert_look_x" in game:
			game.set("invert_look_x",false)
		if "invert_look_y" in game:
			game.set("invert_look_y",false)
