extends SceneTree
const Settings=preload("res://menu/control_settings.gd")
var flags:Dictionary={}
func _initialize()->void: call_deferred("run")

func touch(id:int,point:Vector2,down:bool,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=point
	e.pressed=down
	e.canceled=cancel
	root.push_input(e,true)

func drag(id:int,start:Vector2,d:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=start+d
	e.relative=d
	root.push_input(e,true)

func mouse(point:Vector2,down:bool,emulate:=false)->void:
	var e:=InputEventMouseButton.new()
	e.position=point
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.device=InputEvent.DEVICE_ID_EMULATION if emulate else 0
	root.push_input(e,true)

func snap(name:String)->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in range(2):
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]+name+".png")

func run()->void:
	var size:=root.get_visible_rect().size
	Settings.save_value("top_down",true)
	for asset in ["res://main.tscn","res://levels/night_district.tscn"]:
		var is_night:bool=asset.contains("night_")
		var tag:="night_" if is_night else "store_"
		var g:Node=(load(asset) as PackedScene).instantiate()
		root.add_child(g)
		current_scene=g
		g.set_process(false)
		if not is_night:
			g.player.position=Vector3(-2.05,0,4.5)
			g.move_camera()
		await process_frame
		var p:CanvasLayer=g.pause_panel
		var camera_rect:Rect2=p.camera_button.get_global_rect()
		var start_rect:Rect2=p.start_button.get_global_rect()
		var camera:Vector2=camera_rect.get_center()
		var start:Vector2=start_rect.get_center()
		var hud_clear:bool=start_rect.position.y>=101.0
		var aimed_world:=g.player.position as Vector3
		var hero:Node=g.player
		p.set_fps(true)
		var fps_rect:Rect2=p.overlay.get_global_rect()
		flags[tag+"layout"]=p.camera_button.text=="CAMERA" and p.start_button.text=="START" and camera_rect.position.is_equal_approx(Vector2(size.x-143,90)) and camera_rect.size.is_equal_approx(Vector2(113,55)) and start_rect.position.x<150.0 and hud_clear and not fps_rect.intersects(camera_rect)
		p.set_fps(false)
		var ammo:int=g.ammo
		var count:int=g.wave_actors.size()
		var wave:int=g.wave
		var coins:int=g.money
		var health:int=g.health
		var heading:float=g.yaw
		var previous_mouse:=Vector2(camera.x-12.0,camera.y)
		# Mouse movement may generate hover state; no button on drag/cancel.
		touch(9,camera,true)
		touch(9,camera,false,true)
		flags[tag+"cancel"]=g.top_down and g.look_id<0 and g.ammo==ammo and p.hud_touch_buttons.is_empty()
		var outside:=camera+Vector2(-220,55)
		touch(10,camera,true)
		drag(10,camera,outside-camera)
		touch(10,outside,false)
		flags[tag+"drag_out"]=g.top_down and g.look_id<0 and p.hud_touch_buttons.is_empty()

		# Begin actual left-stick and a short right-aim gesture without firing.
		var move:=size*Vector2(0.22,0.62)
		var aim:=size*Vector2(0.72,0.59)
		touch(11,move,true)
		drag(11,move,Vector2(32.0,22.0))
		touch(12,aim,true)
		drag(12,aim,Vector2(38.0,-15.0))
		var two:bool=g.touch_id==11 and g.look_id==12 and not g.stick.is_zero_approx()
		heading=g.yaw
		touch(13,camera,true)
		mouse(previous_mouse,true,true)
		mouse(previous_mouse,false,true)
		touch(13,camera,false)
		flags[tag+"native_to_shoulder"]=two and not paused and not g.top_down and g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and not Settings.read_top_down() and g.reticle.visible
		flags[tag+"no_ghost"]=g.touch_id<0 and g.look_id<0 and g.shoot_touch<0 and g.stick.is_zero_approx() and not g.top_controls.engaged and p.hud_touch_buttons.is_empty() and not g.pending_touch_shot
		touch(11,move,false)
		touch(12,aim,false)
		flags[tag+"same_state"]=g.player==hero and g.player.position.is_equal_approx(aimed_world) and g.ammo==ammo and g.wave_actors.size()==count and g.wave==wave and g.money==coins and g.health==health and is_equal_approx(heading,g.yaw)
		await snap(tag+"shoulder")
		touch(14,camera,true)
		touch(14,camera,false)
		var expected_angle:=61.38954 if is_night else 56.30993
		flags[tag+"native_to_top_down"]=g.top_down and Settings.read_top_down() and not paused and g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and not g.reticle.visible and g.player==hero
		if is_night:
			flags[tag+"old_camera_geometry"]=absf(rad_to_deg(asin(g.camera.global_basis.z.y))-expected_angle)<0.04 and is_equal_approx(g.camera.size,23.0)
		await snap(tag+"top_down")
		touch(15,start,true)
		touch(15,start,false)
		flags[tag+"native_start"]=paused and p.scrim.visible and not p.camera_button.visible and g.touch_id<0 and g.ammo==ammo
		p.settings_button.pressed.emit()
		var menu:Node=p.settings_panel
		flags[tag+"settings"]=menu.visible and menu.top_down_button.button_pressed and not menu.shoulder_button.disabled
		menu.back_button.pressed.emit()
		p.resume_button.pressed.emit()
		flags[tag+"resume"]=not paused and p.camera_button.visible and p.start_button.visible
		mouse(camera,true)
		mouse(camera,false)
		flags[tag+"mouse_camera"]=not g.top_down and g.ammo==ammo and not g.shoot_mouse
		Settings.save_value("top_down",true)
		g.queue_free()
		await process_frame
	print("QUICK CAMERA ",flags," size=",size)
	quit(0 if not flags.values().has(false) else 1)
