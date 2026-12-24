extends VBoxContainer

const Settings=preload("res://menu/control_settings.gd")
signal back_requested

var game:Node
var top_down_button:Button
var shoulder_button:Button
var view:Label
var sensitivity:Label
var slider:HSlider
var invert_horizontal:CheckButton
var invert_vertical:CheckButton
var save_error:Label
var back_button:Button
var selected_top_down:=true
var night_angle:CheckButton
var density_label:Label
var density_row:HBoxContainer

func _ready()->void:
	add_theme_constant_override("separation",10)
	custom_minimum_size.x=488
	add_label("SETTINGS",43,Color("#ffcd72"))
	add_label("Camera view",24,Color("#fafff1"))
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",9)
	add_child(row)
	var one:=ButtonGroup.new()
	top_down_button=make_button(row,"Top-Down",26)
	shoulder_button=make_button(row,"Over-the-Shoulder",26)
	for b:Button in [top_down_button,shoulder_button]:
		b.toggle_mode=true
		b.button_group=one
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=64
		b.add_theme_stylebox_override("pressed",segment_style(Color("#2c5289"),Color("#97dafa")))
		b.add_theme_stylebox_override("hover_pressed",segment_style(Color("#3566a1"),Color("#c3ebff")))
		b.add_theme_stylebox_override("normal",segment_style(Color("#192741"),Color("#476780")))
		b.add_theme_stylebox_override("focus",segment_style(Color.TRANSPARENT,Color("#ffe49e")))
	top_down_button.pressed.connect(select_mode.bind(true))
	shoulder_button.pressed.connect(select_mode.bind(false))
	view=add_label("",21,Color("#a9eaf0"))
	night_angle=CheckButton.new()
	night_angle.text="Lower overhead angle (48°)"
	night_angle.custom_minimum_size.y=40.0
	night_angle.add_theme_font_size_override("font_size",21)
	add_child(night_angle)
	night_angle.hide()
	night_angle.toggled.connect(update_night_angle)
	density_label=add_label("Open world horde density",21,Color("#a9eaf0"))
	density_label.hide()
	density_row=HBoxContainer.new()
	density_row.add_theme_constant_override("separation",8)
	add_child(density_row)
	density_row.hide()
	for pair in [["Sparse",0.6],["Normal",1.0],["Swarm",1.6]]:
		var b:=make_button(density_row,String(pair[0]),20)
		b.custom_minimum_size=Vector2(120,48)
		b.pressed.connect(update_density.bind(float(pair[1])))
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
	save_error=add_label("Could not save settings.",20,Color("#ffa5a0"))
	save_error.hide()
	back_button=make_button(self,"BACK",24)
	back_button.custom_minimum_size.y=54
	back_button.pressed.connect(func(): back_requested.emit())
	sync_from_disk()

func segment_style(fill:Color,border:Color)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=border
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	return s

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
	if selected_top_down:
		top_down_button.grab_focus()
	else:
		shoulder_button.grab_focus()

func sync_from_disk()->void:
	var file:=Settings.read()
	show_mode(Settings.read_top_down(file))
	night_angle.set_pressed_no_signal(Settings.read_invert(file,"night_low_angle"))
	var value:=Settings.read_sensitivity(file)
	slider.set_value_no_signal(value)
	sensitivity.text="Camera sensitivity  %.2fx" % value
	invert_horizontal.set_pressed_no_signal(Settings.read_invert(file,"invert_look_x"))
	invert_vertical.set_pressed_no_signal(Settings.read_invert(file,"invert_look_y"))

func show_mode(top_down:bool)->void:
	selected_top_down=top_down
	top_down_button.set_pressed_no_signal(top_down)
	shoulder_button.set_pressed_no_signal(not top_down)
	view.text="Selected: Top-Down" if top_down else "Selected: Over-the-Shoulder"
	night_angle.visible=top_down and is_instance_valid(game) and bool(game.get("night_district"))
	var open:=is_instance_valid(game) and bool(game.get("open_world"))
	density_label.visible=open
	density_row.visible=open
	if open:
		density_label.text="Open world horde density  %.1fx" % Settings.read_density()

func select_mode(top_down:bool)->void:
	var result:=Settings.save_value("top_down",top_down)
	if result!=OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	show_mode(top_down)
	if is_instance_valid(game) and game.has_method("set_camera_mode"):
		game.call("set_camera_mode",top_down)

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


func update_density(value:float)->void:
	if Settings.save_value("horde_density",value)!=OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	density_label.text="Open world horde density  %.1fx" % value
	if is_instance_valid(game) and is_instance_valid(game.get("swarm")):
		game.swarm.density=value

func update_night_angle(enabled:bool)->void:
	if not is_instance_valid(game) or not bool(game.get("night_district")):
		return
	if Settings.save_value("night_low_angle",enabled)!=OK:
		sync_from_disk()
		save_error.show()
		return
	save_error.hide()
	game.call("set_night_low_angle",enabled)
