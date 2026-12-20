extends SceneTree
const Settings=preload("res://menu/control_settings.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var default_ok:=Settings.read_top_down()
	var written:=Settings.save_value("look_sensitivity",1.35)==OK
	var title:Node=load("res://menu/title.tscn").instantiate()
	root.add_child(title)
	current_scene=title
	await process_frame
	title.settings_button.pressed.emit()
	var title_open:bool=title.settings.visible and title.settings.top_down_button.button_pressed
	title.settings.shoulder_button.pressed.emit()
	var title_saved:bool=not Settings.read_top_down() and title.settings.shoulder_button.button_pressed
	title.settings.back_button.pressed.emit()
	title.play.pressed.emit()
	var g:Node
	for f in range(120):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("set_camera_mode"):
			g=current_scene
			break
	if not is_instance_valid(g):
		push_error("No gameplay after title play.")
		quit(1)
		return
	g.set_process(false)
	var shoulder_intro:bool=g.intro_playing and g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and not g.ui.visible and g.overhead_panels[0].visible
	g.opening.finish()
	var shoulder_start:bool=not g.top_down and g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and g.reticle.visible and g.overhead_panels[0].visible
	g.pause_panel.start_button.pressed.emit()
	g.pause_panel.settings_button.pressed.emit()
	var menu:Control=g.pause_panel.settings_panel
	var pause_open:bool=paused and menu.visible and menu.shoulder_button.button_pressed
	g.pending_touch_shot=true
	g.look_id=3
	g.top_controls.engaged=true
	g.touch_id=2
	var hp:int=g.pistol_ammo
	var obstacle_count:int=g.map_boxes.size()
	menu.top_down_button.pressed.emit()
	var cutaway:bool=not g.overhead_panels[0].visible and g.map_boxes.size()==obstacle_count
	var live_apply:bool=paused and Settings.read_top_down() and g.top_down and not g.reticle.visible and g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL
	var reset_ok:bool=not g.pending_touch_shot and not g.top_controls.engaged and g.look_id<0 and g.touch_id<0 and g.pistol_ammo==hp
	menu.back_button.pressed.emit()
	g.pause_panel.resume_button.pressed.emit()
	var fresh:Node=load("res://levels/service_lot.tscn").instantiate()
	root.add_child(fresh)
	fresh.set_process(false)
	var carry:bool=fresh.district==2 and fresh.top_down and fresh.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(fresh.look_sensitivity,1.35)
	fresh.queue_free()
	var exit_mode:=true
	if OS.get_cmdline_user_args().has("leave-shoulder"):
		g.pause_panel.start_button.pressed.emit()
		g.pause_panel.settings_button.pressed.emit()
		menu.shoulder_button.pressed.emit()
		exit_mode=not Settings.read_top_down() and not g.top_down
		menu.back_button.pressed.emit()
		g.pause_panel.resume_button.pressed.emit()
	var flags:= [default_ok,written,title_open,title_saved,shoulder_intro,shoulder_start,pause_open,cutaway,live_apply,reset_ok,carry,exit_mode]
	print("CAMERA_OPTIONS ",flags)
	quit(0 if not flags.has(false) else 1)
