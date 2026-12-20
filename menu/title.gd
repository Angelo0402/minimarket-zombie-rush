extends Control

const SettingsPanel=preload("res://menu/settings_panel.gd")
const MenuStyle=preload("res://menu/menu_style.gd")
var items: VBoxContainer
var settings
var settings_button:Button
var play: Button
var multiplayer_button:Button

func _ready()->void:
	var background:=ColorRect.new()
	background.color=Color("#181d32")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop_path:="res://menu/cover.png"
	if ResourceLoader.exists(backdrop_path):
		var still:=TextureRect.new()
		still.texture=load(backdrop_path) as Texture2D
		still.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		still.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(still)
		still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=TextureRect.new()
	var grad:=Gradient.new()
	grad.set_color(0,Color(0.03,0.05,0.11,0.82))
	grad.set_color(1,Color(0.03,0.05,0.11,0.05))
	var grad_tex:=GradientTexture2D.new()
	grad_tex.gradient=grad
	grad_tex.fill_from=Vector2(0,0.5)
	grad_tex.fill_to=Vector2(1,0.5)
	shade.texture=grad_tex
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode=TextureRect.STRETCH_SCALE
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer:=MarginContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	outer.offset_left=72
	outer.offset_top=71
	outer.offset_right=560
	outer.offset_bottom=-65
	items=VBoxContainer.new()
	items.add_theme_constant_override("separation",14)
	outer.add_child(items)
	line(items,"MINIMARKET",62,Color("#ffcd72"))
	line(items,"ZOMBIE RUSH",69,Color("#fafff1"))
	line(items,"SURVIVE THE STREET",24,Color("#a9eaf0"))
	var rule:=ColorRect.new()
	rule.color=Color("#ffcd72")
	rule.custom_minimum_size=Vector2(132,5)
	rule.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	items.add_child(rule)
	play=button(items,"PLAY",true)
	play.pressed.connect(start_run)
	multiplayer_button=button(items,"MULTIPLAYER (LAN)")
	multiplayer_button.pressed.connect(open_multiplayer)
	settings_button=button(items,"SETTINGS")
	settings_button.pressed.connect(open_settings)
	line(items,"WARDROBE IN PAUSE  •  LAN CO-OP",16,Color("#a9c6d4"))
	settings=SettingsPanel.new()
	outer.add_child(settings)
	settings.back_requested.connect(close_settings)
	settings.hide()
	play.grab_focus()

func line(parent:Container, value:String, size:int, color:Color)->Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_constant_override("outline_size",9)
	label.add_theme_color_override("font_outline_color",Color("#161731"))
	parent.add_child(label)
	return label

func button(parent:Container,label_text:String,primary:bool=false)->Button:
	var b:=Button.new()
	b.text=label_text
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size=Vector2(386,66)
	b.add_theme_font_size_override("font_size",27)
	MenuStyle.style_button(b,primary)
	parent.add_child(b)
	return b

func open_settings()->void:
	items.hide()
	settings.open()

func close_settings()->void:
	settings.hide()
	items.show()
	settings_button.grab_focus()

func _unhandled_input(event:InputEvent)->void:
	if is_instance_valid(settings) and settings.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_settings()

## PRUEBA entry only: opens the LAN co-op lobby panel (host or join by
## IP/code, same Wi-Fi). Solo PLAY
## (start_run/main.tscn) is untouched; lobby BACK returns here with no peer.
## Cross-WiFi Find Match still needs Angelo's service decision — not faked.
func open_multiplayer()->void:
	multiplayer_button.disabled=true
	get_tree().set_meta("coop_from_menu",true)
	var err:=get_tree().change_scene_to_file("res://coop/coop_lobby.tscn")
	if err!=OK:
		get_tree().remove_meta("coop_from_menu")
		multiplayer_button.disabled=false
		push_error("Multiplayer lobby failed to open: %d" % err)

func start_run()->void:
	play.disabled=true
	get_tree().remove_meta("run_checkpoint")
	get_tree().remove_meta(&"riverfront_aid_claimed")
	get_tree().remove_meta(&"riverfront_route_phase")
	get_tree().set_meta("play_intro",true)
	get_tree().change_scene_to_file("res://main.tscn")
