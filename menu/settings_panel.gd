extends VBoxContainer

const Settings=preload("res://menu/control_settings.gd")
signal back_requested
signal music_volume_changed(value:float)

var game:Node
var sensitivity:Label
var slider:HSlider
var invert_horizontal:CheckButton
var invert_vertical:CheckButton
var music_label:Label
var music_slider:HSlider
var save_error:Label
var back_button:Button
var tabs:TabContainer
var resolution:OptionButton
var visual_profile:OptionButton

func _ready()->void:
	add_theme_constant_override("separation",10)
	custom_minimum_size.x=488
	add_label("SETTINGS",43,Color("#ffcd72"))
	tabs = TabContainer.new()
	tabs.name = "SettingsCategories"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 24)
	add_child(tabs)
	var controls := make_category("Controls")
	var audio := make_category("Audio")
	var graphics := make_category("Graphics")
	sensitivity=add_label("",24,Color("#fafff1"),controls)
	slider=HSlider.new()
	slider.min_value=0.25
	slider.max_value=3.0
	slider.step=0.05
	slider.custom_minimum_size.y=47
	controls.add_child(slider)
	slider.value_changed.connect(update_sensitivity)
	invert_horizontal=add_invert("Invert horizontal look","invert_look_x",controls)
	invert_vertical=add_invert("Invert vertical look","invert_look_y",controls)
	music_label=add_label("",24,Color("#fafff1"),audio)
	music_slider=HSlider.new()
	music_slider.min_value=0.0
	music_slider.max_value=1.0
	music_slider.step=0.05
	music_slider.custom_minimum_size.y=47
	audio.add_child(music_slider)
	music_slider.value_changed.connect(update_music_volume)
	add_label("3D Resolution",24,Color("#fafff1"),graphics)
	resolution = OptionButton.new()
	resolution.add_item("Native (100%)")
	resolution.add_item("Reduced (75%)")
	resolution.custom_minimum_size.y = 54
	resolution.add_theme_font_size_override("font_size", 24)
	graphics.add_child(resolution)
	resolution.item_selected.connect(update_render_scale)
	add_label("Visual Quality",24,Color("#fafff1"),graphics)
	visual_profile = OptionButton.new()
	visual_profile.name = "VisualProfile"
	visual_profile.add_item("Performance")
	visual_profile.add_item("Balanced")
	visual_profile.add_item("Quality")
	visual_profile.custom_minimum_size.y = 54
	visual_profile.add_theme_font_size_override("font_size", 24)
	graphics.add_child(visual_profile)
	visual_profile.item_selected.connect(update_visual_profile)
	add_label("Atmosphere FX",24,Color("#fafff1"),graphics)
	var fx_quality:=OptionButton.new()
	fx_quality.name="AtmosphereQuality"
	fx_quality.add_item("Mobile low")
	fx_quality.add_item("Mobile high")
	fx_quality.custom_minimum_size.y=48
	graphics.add_child(fx_quality)
	fx_quality.item_selected.connect(func(index:int)->void:
		if get_node_or_null("/root/AtmosphereFx"):
			get_node("/root/AtmosphereFx").set_quality(index)
	)
	for effect in ["sss","reflect","caustics","fog"]:
		var toggle:=CheckButton.new()
		toggle.text=effect
		toggle.button_pressed=true
		toggle.toggled.connect(func(on:bool)->void:
			if get_node_or_null("/root/AtmosphereFx"):
				get_node("/root/AtmosphereFx").set_effect(effect,on)
		)
		graphics.add_child(toggle)
	save_error=add_label("Could not save settings.",20,Color("#ffa5a0"))
	save_error.hide()
	back_button=make_button(self,"BACK",24)
	back_button.custom_minimum_size.y=54
	back_button.pressed.connect(func(): back_requested.emit())
	sync_from_disk()

func make_category(label: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = label
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tabs.add_child(scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 12)
	scroll.add_child(options)
	return options

func add_label(text:String,points:int,tint:Color,parent:Container=null)->Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_outline_color",Color("#151a2c"))
	l.add_theme_constant_override("outline_size",6)
	(self if parent == null else parent).add_child(l)
	return l

func make_button(parent:Container,text:String,points:int)->Button:
	var b:=Button.new()
	b.text=text
	b.add_theme_font_size_override("font_size",points)
	parent.add_child(b)
	return b

func add_invert(text:String,key:String,parent:Container)->CheckButton:
	var b:=CheckButton.new()
	b.text=text
	b.custom_minimum_size.y=45
	b.add_theme_font_size_override("font_size",22)
	parent.add_child(b)
	b.toggled.connect(update_invert.bind(key))
	return b

func open(active_game:Node=null)->void:
	game=active_game
	save_error.hide()
	sync_from_disk()
	show()
	tabs.current_tab = 0
	slider.grab_focus()
func sync_from_disk()->void:
	var file:=Settings.read()
	var value:=Settings.read_sensitivity(file)
	slider.set_value_no_signal(value)
	sensitivity.text="Camera sensitivity  %.2fx" % value
	var music_value:=Settings.read_music_volume(file)
	music_slider.set_value_no_signal(music_value)
	music_label.text="Menu music  %d%%" % roundi(music_value*100.0)
	invert_horizontal.set_pressed_no_signal(Settings.read_invert(file,"invert_look_x"))
	invert_vertical.set_pressed_no_signal(Settings.read_invert(file,"invert_look_y"))
	resolution.select(1 if is_equal_approx(Settings.read_render_scale(file),0.75) else 0)
	visual_profile.select(Settings.VISUAL_PROFILES.find(Settings.read_visual_profile(file)))

func update_sensitivity(value:float)->void:
	if Settings.save_value("look_sensitivity",value)!=OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	sensitivity.text="Camera sensitivity  %.2fx" % value
	if is_instance_valid(game) and game.has_method("set_look_sensitivity"):
		game.call("set_look_sensitivity",value)

func update_invert(enabled:bool,key:String)->void:
	if Settings.save_value(key,enabled)!=OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	if is_instance_valid(game) and key in game:
		game.set(key,enabled)

func update_music_volume(value:float)->void:
	if Settings.save_value("music_volume",value)!=OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	music_label.text="Menu music  %d%%" % roundi(value*100.0)
	music_volume_changed.emit(value)


func update_render_scale(index: int) -> void:
	if index < 0 or index > 1:
		return
	var scale3d := 0.75 if index == 1 else 1.0
	if Settings.save_value("render_scale", scale3d) != OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	get_viewport().scaling_3d_scale = scale3d


func update_visual_profile(index: int) -> void:
	if index < 0 or index >= Settings.VISUAL_PROFILES.size():
		return
	var value: String = Settings.VISUAL_PROFILES[index]
	if Settings.save_visual_profile(value) != OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	if is_instance_valid(game):
		var visual_pass := game.get_node_or_null("DotVisualPass")
		if is_instance_valid(visual_pass) and visual_pass.has_method("apply_profile"):
			visual_pass.call("apply_profile", value)
