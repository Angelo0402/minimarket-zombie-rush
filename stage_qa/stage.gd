extends "res://main.gd"
const Locker := preload("res://wardrobe/wardrobe_panel.gd")
const Fit := preload("res://wardrobe/wardrobe_fit.gd")
const Profile := preload("res://wardrobe/wardrobe_profile.gd")
var locker: HBoxContainer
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
	cam.look_at(Vector3(0,-2.05,0))
	cam.current=true
	box(self,Vector3(0,-0.32,0),Vector3(17,0.32,5),mat(Color("#274351")))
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
	player.scale=Vector3.ONE*0.82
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
	var header:=Label.new()
	header.text="NIGHT DISTRICT   /   SAFE ROOM\nOFFLINE PREVIEW  •  NO MATCHMAKING"
	header.position=Vector2(36,21)
	header.add_theme_font_size_override("font_size",21)
	layout.add_child(header)
	var backdrop:=PanelContainer.new()
	layout.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	backdrop.offset_left=-418
	backdrop.offset_right=418
	backdrop.offset_top=-472
	backdrop.offset_bottom=-2
	locker=Locker.new()
	backdrop.add_child(locker)
	locker.open_wardrobe(self)
	locker.back_button.text="READY • ENTER DISTRICT"
	locker.back_requested.connect(enter_district,CONNECT_ONE_SHOT)

func enter_district()->void:
	locker.dismiss()
	get_tree().change_scene_to_file.call_deferred("res://levels/night_district.tscn")
