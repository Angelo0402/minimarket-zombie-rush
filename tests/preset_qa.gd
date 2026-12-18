extends SceneTree

const Profile=preload("res://wardrobe/wardrobe_profile.gd")
const Controls=preload("res://menu/control_settings.gd")
var checks:Dictionary={}
var out:=""
var g:Node3D

func _initialize()->void:
	call_deferred("run")

func frames(n:=2)->void:
	for i in range(n):
		await process_frame

func evt(p:Vector2,down:bool,index:=3,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.position=p
	e.index=index
	e.pressed=down
	e.canceled=cancel
	root.push_input(e,true)

func tap_control(c:Control,i:=3)->void:
	var at:=c.get_global_rect().get_center()
	evt(at,true,i)
	evt(at,false,i)

func snap(file:String)->void:
	if out.is_empty() or DisplayServer.get_name()=="headless":
		return
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(file+".png"))

func menu_open()->Node:
	tap_control(g.pause_panel.start_button)
	await frames()
	tap_control(g.pause_panel.wardrobe_button)
	await frames()
	return g.pause_panel.wardrobe_panel


func type_name(menu:Node, text:String)->void:
	tap_control(menu.preset_name)
	for code:int in text.to_ascii_buffer():
		var e:=InputEventKey.new()
		e.pressed=true
		e.unicode=code
		e.keycode=code
		root.push_input(e,true)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(1280,720) if args[0].contains("1280") else Vector2i(1560,720)
	out=args[0]
	var relaunch:=args.size()>1
	if not relaunch:
		Profile.save(Profile.defaults())
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await frames(4)
	g=current_scene
	g.set_process(false)
	var menu:=await menu_open()
	var area:=root.get_visible_rect()
	print("TEST_SIZE ", root.size, " , virtual ",area, " , menu ",menu.get_global_rect())
	checks.layout=area.grow(0.5).encloses(menu.get_global_rect()) and area.encloses(menu.preset_save.get_global_rect()) and area.encloses(menu.preset_apply.get_global_rect())
	if not relaunch:
		checks.auto_default=not menu.state.manual
		tap_control(menu.next_button)
		tap_control(menu.swatches[4])
		var first:Dictionary=menu.state.duplicate(true)
		type_name(menu,"Blue Jacket")
		checks.touch_name=menu.preset_name.text=="Blue Jacket"
		tap_control(menu.preset_save)
		tap_control(menu.slot_buttons[1])
		tap_control(menu.next_button)
		tap_control(menu.swatches[2])
		var second:Dictionary=menu.state.duplicate(true)
		type_name(menu,"Rust Beanie")
		tap_control(menu.preset_save)
		checks.two=menu.preset_ids==PackedStringArray(["Blue Jacket","Rust Beanie"])
		tap_control(menu.preset_prev)
		checks.browse_not_apply=menu.state==second
		tap_control(menu.preset_apply)
		checks.applied=menu.state==first and Profile.read()==first
		checks.active=menu.preset_line.text.ends_with("[Active]")
	else:
		checks.reload_names=menu.preset_ids==PackedStringArray(["Blue Jacket","Rust Beanie"])
		checks.reload_current=menu.preset_line.text.ends_with("[Active]")
		tap_control(menu.preset_next)
		tap_control(menu.preset_apply)
		checks.reload_apply=menu.state.styles.head==1 and menu.state.colors.head.is_equal_approx(Color("#b36b48")) and menu.preset_line.text.ends_with("[Active]")
	await snap("preset")
	print("PRESET_QA ",JSON.stringify(checks))
	quit(0 if not checks.values().has(false) else 1)
