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

func _ready()->void:
	add_theme_constant_override("separation",10)
	custom_minimum_size.x=488
	add_label("SETTINGS",43,Color("#ffcd72"))
	sensitivity=add_label("",24,Color("#fafff1"))
	slider=HSlider.new()
	slider.min_value=0.25
	slider.max_value=3.0
	slider.step=0.05
	slider.custom_minimum_size.y=47
	add_child(slider)
	slider.value_changed.connect(update_sensitivity)
	invert_horizontal=add_invert("Invert horizontal look","invert_look_x")
	invert_vertical=add_invert("Invert vertical look","invert_look_y")
	music_label=add_label("",24,Color("#fafff1"))
	music_slider=HSlider.new()
	music_slider.min_value=0.0
	music_slider.max_value=1.0
	music_slider.step=0.05
	music_slider.custom_minimum_size.y=47
	add_child(music_slider)
	music_slider.value_changed.connect(update_music_volume)
	save_error=add_label("Could not save settings.",20,Color("#ffa5a0"))
	save_error.hide()
	back_button=make_button(self,"BACK",24)
	back_button.custom_minimum_size.y=54
	back_button.pressed.connect(func(): back_requested.emit())
	sync_from_disk()

func add_label(text:String,points:int,tint:Color)->Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_outline_color",Color("#151a2c"))
	l.add_theme_constant_override("outline_size",6)
	add_child(l)
	return l

func make_button(parent:Container,text:String,points:int)->Button:
	var b:=Button.new()
	b.text=text
	b.add_theme_font_size_override("font_size",points)
	parent.add_child(b)
	return b

func add_invert(text:String,key:String)->CheckButton:
	var b:=CheckButton.new()
	b.text=text
	b.custom_minimum_size.y=45
	b.add_theme_font_size_override("font_size",22)
	add_child(b)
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
	invert_horizontal.set_pressed_no_signal(Settings.read_invert(file,"invert_look_x"))
	invert_vertical.set_pressed_no_signal(Settings.read_invert(file,"invert_look_y"))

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
	music_label.text="Music volume  %d%%" % roundi(value*100.0)
	music_volume_changed.emit(value)
