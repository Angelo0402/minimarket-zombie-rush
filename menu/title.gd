extends Control

const SettingsPanel=preload("res://menu/settings_panel.gd")
var items: VBoxContainer
var settings
var settings_button:Button
var play: Button
var multiplayer_button:Button
var endless_button:Button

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
	var shade:=ColorRect.new()
	shade.color=Color(0.04,0.06,0.12,0.39)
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
	play=button(items,"PLAY")
	play.pressed.connect(start_run)
	endless_button=button(items,"ENDLESS")
	endless_button.pressed.connect(start_endless_run)
	multiplayer_button=button(items,"MULTIPLAYER (LAN)")
	multiplayer_button.pressed.connect(open_multiplayer)
	settings_button=button(items,"SETTINGS")
	settings_button.pressed.connect(open_settings)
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

func button(parent:Container,label_text:String)->Button:
	var b:=Button.new()
	b.text=label_text
	b.custom_minimum_size=Vector2(386,66)
	b.add_theme_font_size_override("font_size",27)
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
	get_tree().remove_meta("endless_run")
	get_tree().set_meta("coop_from_menu",true)
	var err:=get_tree().change_scene_to_file("res://coop/coop_lobby.tscn")
	if err!=OK:
		get_tree().remove_meta("coop_from_menu")
		multiplayer_button.disabled=false
		push_error("Multiplayer lobby failed to open: %d" % err)

## ENDLESS (bloque8): same street, director rounds forever — dogs
## 5/10/15, boss 11/22, mixed 20+. Meta read once by main._ready;
## PLAY/MULTIPLAYER clear it so campaign/co-op stay untouched.
func start_endless_run()->void:
	endless_button.disabled=true
	play.disabled=true
	get_tree().remove_meta("run_checkpoint")
	get_tree().remove_meta(&"riverfront_aid_claimed")
	get_tree().remove_meta(&"riverfront_route_phase")
	get_tree().remove_meta("play_intro")
	get_tree().set_meta("endless_run",true)
	get_tree().change_scene_to_file("res://main.tscn")

func start_run()->void:
	play.disabled=true
	get_tree().remove_meta("endless_run")
	get_tree().remove_meta("run_checkpoint")
	get_tree().remove_meta(&"riverfront_aid_claimed")
	get_tree().remove_meta(&"riverfront_route_phase")
	get_tree().set_meta("play_intro",true)
	get_tree().change_scene_to_file("res://main.tscn")
