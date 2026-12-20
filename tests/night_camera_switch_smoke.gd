extends SceneTree
## Use an isolated XDG_DATA_HOME because Settings changes real preferences.
const Settings=preload("res://menu/control_settings.gd")
var game:Node
var flags:Dictionary={}

func _initialize()->void: call_deferred("check")
func tap(index:int,spot:Vector2,pressed:bool,canceled:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=spot
	e.pressed=pressed
	e.canceled=canceled
	root.push_input(e,true)

func drag(index:int,start:Vector2,delta:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=index
	e.position=start+delta
	e.relative=delta
	root.push_input(e,true)

func project(v:Vector3)->Vector2:
	return game.camera.unproject_position(v)

func snap(suffix:String)->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in range(2):
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0]+suffix+".png")

func check()->void:
	# Set the preference via the actual title settings, not a direct game flag.
	var title:Node=load("res://menu/title.tscn").instantiate()
	root.add_child(title)
	title.settings_button.pressed.emit()
	title.settings.shoulder_button.pressed.emit()
	flags.title_persistence=not Settings.read_top_down()
	title.queue_free()
	await process_frame
	var scene:=load("res://levels/night_district.tscn") as PackedScene
	game=scene.instantiate()
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	await process_frame
	flags.owns_profile=game.night_district and not game.top_down and game.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and game.reticle.visible

	# Shoulder movement uses view-relative yaw; both native touch indices work.
	game.yaw=0.25
	game.pitch=-0.10
	game.move_camera()
	var vx:=Vector2(0,-1)
	var expected:=Basis(Vector3.UP,game.yaw)*Vector3.FORWARD
	flags.shoulder_forward=game.movement_world(vx).dot(expected)>0.9999
	var size:=root.get_visible_rect().size
	var left:=size*Vector2(0.25,0.67)
	var fire:Vector2=game.fire_button_center()
	var origin:Vector3=game.player.position
	var ammo:int=game.ammo
	tap(7,left,true)
	drag(7,left,Vector2(13,-51))
	tap(8,fire,true)
	drag(8,fire,Vector2(36,-15))
	game._process(1.0/60)
	flags.shoulder_touch=game.ammo==ammo-1 and game.player.position.distance_to(origin)>0.015 and absf(game.yaw-0.25)>0.03 and game.shoot_touch==8 and game.touch_id==7 and not game.top_controls.engaged
	tap(7,left,false,true)
	tap(8,fire,false,true)
	flags.shoulder_cancel=game.touch_id<0 and game.shoot_touch<0 and not game.pending_touch_shot

	var atmosphere:=game.get_node("NightDistrictAtmosphere")
	atmosphere._process(0)
	var facing:=Vector3.FORWARD.rotated(Vector3.UP,atmosphere.torch_anchor.rotation.y)
	flags.shoulder_torch=facing.dot(game.top_heading())>0.9999 and game.player.position.distance_to(atmosphere.torch_anchor.global_position)<0.003
	# Actual overturned bus, approached from its north side in shoulder.
	game.player.position=Vector3(-5.5,0.0,-0.31)
	game.yaw=0.0
	game.move_camera()
	var pinned:float=game.camera_extension
	var tight:Vector3=game.camera.position
	var inside:=false
	for box:AABB in game.map_boxes:
		inside=inside or box.has_point(tight)
	game.player.position=Vector3(-2.15,0,9.5)
	game.move_camera()
	flags.shoulder_cover=pinned<0.60 and not inside and game.camera_extension>2.3 and game.player.visible
	await snap("shoulder")

	# Pause choices are active and take effect in the same scene, persisting disk.
	game.pause_panel.start_button.pressed.emit()
	game.pause_panel.settings_button.pressed.emit()
	var menu:Control=game.pause_panel.settings_panel
	flags.both_available=paused and menu.visible and not menu.shoulder_button.disabled and not menu.top_down_button.disabled and menu.shoulder_button.button_pressed
	var match_hero:Node=game.player
	menu.top_down_button.pressed.emit()
	flags.top_down_live=paused and Settings.read_top_down() and game.top_down and game.player==match_hero and game.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and not game.reticle.visible and game.camera.global_basis.z.x>0.2 and game.camera.global_basis.z.y>0.8
	menu.back_button.pressed.emit()
	game.pause_panel.resume_button.pressed.emit()
	var right:=size*Vector2(0.70,0.61)
	var movement:=Vector2(-25,-45)
	var aim:=Vector2(38,-20)
	var start:Vector3=game.player.global_position
	var old_yaw:float=game.yaw
	tap(7,left,true)
	tap(9,right,true)
	drag(7,left,movement)
	drag(9,right,aim)
	game._process(1.0/60)
	var delta:Vector2=project(game.player.global_position)-project(start)
	var head:Vector2=project(game.player.global_position+game.top_heading())-project(game.player.global_position)
	flags.top_down_touch=delta.normalized().dot(movement.normalized())>0.999 and head.normalized().dot(aim.normalized())>0.999 and game.look_id==9 and game.touch_id==7 and not is_equal_approx(old_yaw,game.yaw)
	atmosphere._process(0)
	flags.top_down_torch=Vector3.FORWARD.rotated(Vector3.UP,atmosphere.torch_anchor.rotation.y).dot(game.top_heading())>0.9999
	tap(7,left,false,true)
	tap(9,right,false,true)
	await snap("top_down")

	game.pause_panel.start_button.pressed.emit()
	game.pause_panel.settings_button.pressed.emit()
	menu.shoulder_button.pressed.emit()
	flags.shoulder_live=paused and not Settings.read_top_down() and not game.top_down and game.player==match_hero and game.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and game.reticle.visible and menu.view.text=="Selected: Over-the-Shoulder"
	menu.back_button.pressed.emit()
	game.pause_panel.resume_button.pressed.emit()
	var reloaded:Node=scene.instantiate()
	root.add_child(reloaded)
	reloaded.set_process(false)
	flags.reload_shoulder=not reloaded.top_down and reloaded.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and reloaded.reticle.visible
	reloaded.queue_free()
	print("NIGHT CAMERA SWITCH ",flags, " pinned=",pinned, " view=",size)
	quit(0 if not flags.values().has(false) else 1)
