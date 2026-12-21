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

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
	Profile.save(Profile.defaults())
	Controls.save_value("top_down",false)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await frames(3)
	g=current_scene
	g.set_process(false)
	g.player.position=Vector3(0,0,7.2) # Controlled pose to prove zone override.
	g.move_camera()
	await frames(4)
	var original_boxes:int=g.map_boxes.size()
	var equip:Node3D=g.pistol_mesh
	var skin:Node=g.player.get_node("ShopReferenceOutfit")
	var day:Node=g.player.get_node("DayReferenceOutfit")
	var rig:Skeleton3D=g.player.get_node("CharacterSkeleton")
	var fit:Node=g.player.get_node("WardrobeFit")
	checks.auto_in_shop=skin.indoors and not day.active and not fit.state.manual and rig.get_bone_count()==15
	var menu:=await menu_open()
	checks.native_menu=paused and menu.is_visible_in_tree() and not g.pause_panel.pause_items.is_visible_in_tree()
	var before_cancel:=Profile.read()
	var disputed:Vector2=menu.next_button.get_global_rect().get_center()
	evt(disputed,true,3)
	evt(disputed,true,6)
	evt(disputed,false,6)
	evt(disputed,false,3,true)
	checks.cancel_and_second_finger_do_not_act=Profile.read()==before_cancel and menu.state==before_cancel and menu.held_touch<0
	var scene_before:Node=current_scene
	var pos:Vector3=g.player.position
	var ammo:int=g.pistol_ammo
	var health:int=g.health
	var coins:int=g.money
	# Manual mix: jacket, beanie, work pants, trainers, square shades.
	tap_control(menu.next_button)
	tap_control(menu.swatches[4])
	var top:Color=menu.state.colors.top
	tap_control(menu.slot_buttons[1])
	tap_control(menu.next_button)
	tap_control(menu.swatches[2])
	tap_control(menu.slot_buttons[2])
	tap_control(menu.prev_button)
	tap_control(menu.swatches[1])
	tap_control(menu.slot_buttons[3])
	tap_control(menu.prev_button)
	tap_control(menu.slot_buttons[4])
	tap_control(menu.next_button)
	var slider:HSlider=menu.sliders[0]
	var fraction:=slider.get_global_rect().position+slider.get_global_rect().size*Vector2(0.13,0.5)
	evt(fraction,true,5)
	evt(fraction,false,5)
	await frames()
	var saved:=Profile.read()
	checks.independent_mix=saved.styles=={"top":1,"head":1,"pants":2,"shoes":2,"glasses":1} and saved.colors.top.is_equal_approx(top) and saved.colors.head!=saved.colors.pants
	checks.custom_channel=absf(saved.colors.glasses.r-0.13)<0.005 and saved.colors.glasses.g==Profile.defaults().colors.glasses.g
	checks.manual_applied=fit.state.manual and not skin.indoors and not day.active and fit.pieces.top[0].visible and fit.pieces.glasses[0].visible
	checks.preview_separate=is_instance_valid(menu.preview_fit) and menu.preview_fit.state==fit.state and menu.preview_actor.get_world_3d()!=g.get_world_3d()
	checks.no_combat_consequences=g.player.position==pos and g.health==health and g.money==coins and g.pistol_ammo==ammo and g.pistol_mesh==equip and g.map_boxes.size()==original_boxes and scene_before==current_scene
	await snap("01_manual_preview")
	tap_control(menu.turn_button)
	await frames()
	await snap("02_turned_preview")
	tap_control(menu.back_button)
	await frames()
	checks.back_stays_paused=paused and not menu.visible and g.pause_panel.pause_items.visible
	g.pause_panel.toggle_pause()
	await frames(3)
	g.player.position=Vector3(11.3,0,85.1)
	g.move_camera()
	await frames(3)
	checks.manual_crosses_day_zone=not day.active and fit.pieces.top[0].visible and g.player.get_meta("wardrobe_manual")
	menu=await menu_open()
	tap_control(menu.auto_button)
	await frames()
	checks.auto_restores_day_outfit=not fit.state.manual and day.active and not fit.pieces.top[0].visible and not Profile.read().manual
	tap_control(menu.next_button)
	await frames()
	tap_control(menu.back_button)
	g.pause_panel.toggle_pause()
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	await frames(3)
	g=current_scene
	g.set_process(false)
	var reopened:Node=g.player.get_node("WardrobeFit")
	checks.persists_through_scene=g.night_district and reopened.state.manual and reopened.state==Profile.read() and reopened.pieces.head[0].visible and reopened.pieces.glasses[0].visible
	var preceding:PackedScene=load("res://main.tscn")
	change_scene_to_packed(preceding)
	await scene_changed
	await frames(3)
	g=current_scene
	g.set_process(false)
	checks.fresh_instance_applies_without_opening=g.player.get_node("WardrobeFit").state==Profile.read() and g.player.get_meta("wardrobe_manual")
	# Size and controls must fit both Android landscape and desktop widths.
	menu=await menu_open()
	var area:=root.get_visible_rect()
	checks.layout_fits=area.grow(0.5).encloses(menu.get_global_rect()) and area.encloses(menu.back_button.get_global_rect())
	print("WARDROBE_QA ",JSON.stringify(checks))
	quit(0 if not checks.values().has(false) else 1)
