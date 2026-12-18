extends "res://main.gd"
const Locker := preload("res://wardrobe/wardrobe_panel.gd")
const Fit := preload("res://wardrobe/wardrobe_fit.gd")
const Profile := preload("res://wardrobe/wardrobe_profile.gd")
var locker: HBoxContainer
var wardrobe_button: Button
var launch_button: Button
var wardrobe_shell: PanelContainer
var actions: VBoxContainer
var touch_owner := -1
var touched: Button
var seats: Array[Label3D] = []

func _ready()->void:
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	if ProjectSettings.get_setting("application/config/name") != "MZR Isolated Wardrobe QA":
		push_error("Use the isolated QA project; do not open this scene in a campaign installation.")
		return
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#101a26")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c3dfed")
	env.environment.ambient_light_energy=0.85
	add_child(env)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-35,40,0)
	key.light_energy=1.0
	add_child(key)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.6
	cam.position=Vector3(0,5,-16)
	add_child(cam)
	cam.look_at(Vector3(0,-0.25,0))
	cam.current=true
	box(self,Vector3(0,-0.32,-4),Vector3(24,0.32,20),mat(Color("#274351")))

	var concrete:=mat(Color("#34414a"))
	var steel:=mat(Color("#233844"),0.43,0.0,0.3)
	var light_bar:=mat(Color("#96f7d4"),0.38,1.5)
	box(self,Vector3(0,2.4,1.6),Vector3(24,7,0.23),concrete)
	for h in range(14):
		box(self,Vector3(0,0.18+0.23*h,1.39),Vector3(5.84,0.095,0.12),steel)
	for x in [-7.0,-5.4,-3.8,3.8,5.4,7.0]:
		box(self,Vector3(x,1.3,1.16),Vector3(1.22,2.55,0.45),steel)
		box(self,Vector3(x+0.40,1.30,0.91),Vector3(0.13,0.33,0.18),mat(Color("#9aabad")))
		for h in range(3):
			box(self,Vector3(x,2.03+0.12*h,0.91),Vector3(0.57,0.045,0.03),mat(Color("#111923")))
	for x in [-5.7,0.0,5.7]:
		box(self,Vector3(x,3.6,1.25),Vector3(2.78,0.17,0.3),light_bar)
	box(self,Vector3(0,3.88,1.33),Vector3(17,0.11,0.20),steel)
	for i in range(4):
		var x:=3.05*(1.5-i)
		box(self,Vector3(x,-0.07,0),Vector3(2.45,0.22,2.0),mat(Color("#343f54")))
		box(self,Vector3(x,-0.025,-1),Vector3(2.25,0.04,0.04),mat(Color("#4ef6cd") if i==0 else Color("#5b7290"),0.6,0.65))
		var seat:=Label3D.new()
		seat.text="01  •  LOCAL" if i==0 else "0%d  •  OPEN" % (i+1)
		seat.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		seat.font_size=48
		seat.pixel_size=0.006
		seat.position=Vector3(x,0.52 if i>0 else 0.20,-1.22)
		add_child(seat)
		seats.append(seat)
	player=Node3D.new()
	player.position=Vector3(4.575,0.05,0)
	player.scale=Vector3.ONE*1.35
	add_child(player)
	character(player,false)
	for weapon in [pistol_mesh,rifle_mesh]+special_meshes.values():
		weapon.hide()
	Fit.install(player).apply(Profile.read())
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	var layout:=Control.new()
	overlay.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var header_back:=ColorRect.new()
	header_back.position=Vector2(22,11)
	header_back.size=Vector2(523,90)
	header_back.color=Color("#101923ee")
	header_back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layout.add_child(header_back)
	var header:=Label.new()
	header.text="NIGHT DISTRICT  /  SAFE ROOM\nOFFLINE PREVIEW   •   LOCAL SESSION"
	header.position=Vector2(36,21)
	header.add_theme_font_size_override("font_size",27)
	layout.add_child(header)
	actions=VBoxContainer.new()
	layout.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	actions.offset_left=220
	actions.offset_right=550
	actions.offset_top=-139
	actions.offset_bottom=-23
	actions.add_theme_constant_override("separation",12)
	wardrobe_button=make_action("WARDROBE")
	launch_button=make_action("READY")
	var amber:=StyleBoxFlat.new()
	amber.bg_color=Color("#f1c36e")
	amber.set_corner_radius_all(5)
	launch_button.add_theme_stylebox_override("normal",amber)
	launch_button.add_theme_color_override("font_color",Color("#1b2028"))
	wardrobe_button.pressed.connect(show_wardrobe)
	launch_button.pressed.connect(enter_district)
	wardrobe_shell=PanelContainer.new()
	layout.add_child(wardrobe_shell)
	wardrobe_shell.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	wardrobe_shell.offset_left=-418
	wardrobe_shell.offset_right=418
	wardrobe_shell.offset_top=-248
	wardrobe_shell.offset_bottom=248
	var opaque:=StyleBoxFlat.new()
	opaque.bg_color=Color("#151e28")
	opaque.set_border_width_all(2)
	opaque.border_color=Color("#457781")
	opaque.content_margin_left=16
	opaque.content_margin_right=16
	opaque.content_margin_top=16
	opaque.content_margin_bottom=16
	wardrobe_shell.add_theme_stylebox_override("panel",opaque)
	locker=Locker.new()
	wardrobe_shell.add_child(locker)
	locker.back_button.text="BACK TO LOBBY"
	locker.back_requested.connect(close_wardrobe)
	wardrobe_shell.hide()
	set_process_input(true)

func make_action(title_text:String)->Button:
	var btn:=Button.new()
	btn.text=title_text
	btn.custom_minimum_size.y=50
	btn.add_theme_font_size_override("font_size",24)
	actions.add_child(btn)
	return btn

func show_wardrobe()->void:
	actions.hide()
	wardrobe_shell.show()
	locker.open_wardrobe(self)

func close_wardrobe()->void:
	locker.dismiss()
	wardrobe_shell.hide()
	actions.show()

func _input(e:InputEvent)->void:
	if not is_instance_valid(actions) or not actions.is_visible_in_tree() or not e is InputEventScreenTouch:
		return
	if e.pressed and not e.canceled and touch_owner < 0:
		for btn:Button in [wardrobe_button,launch_button]:
			if btn.get_global_rect().has_point(e.position):
				touched=btn
				touch_owner=e.index
				get_viewport().set_input_as_handled()
				return
	elif e.index==touch_owner and not e.pressed:
		var btn:=touched
		touched=null
		touch_owner=-1
		get_viewport().set_input_as_handled()
		if not e.canceled and btn.get_global_rect().has_point(e.position):
			btn.pressed.emit()

func enter_district()->void:
	actions.hide()
	get_tree().change_scene_to_file.call_deferred("res://levels/night_district.tscn")
