extends SceneTree

const Settings=preload("res://menu/control_settings.gd")
var g:Node3D
var checks:Dictionary={}
func _initialize()->void:
	call_deferred("run")

func frames(n:int=2)->void:
	for i in n:
		await process_frame

func axis(a:int,v:float,id:=2)->void:
	var e:=InputEventJoypadMotion.new()
	e.device=id
	e.axis=a
	e.axis_value=v
	root.push_input(e)

func button(b:int, pressed:bool)->void:
	var e:=InputEventJoypadButton.new()
	e.device=2
	e.button_index=b
	e.pressed=pressed
	root.push_input(e)

func run()->void:
	Settings.save_value("top_down",false)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await frames(3)
	g=current_scene
	g.set_process(false)
	axis(JOY_AXIS_LEFT_X,0.10)
	checks.no_drift=g.movement_input().is_zero_approx()
	axis(JOY_AXIS_LEFT_X,0.86)
	checks.walk_intent=g.movement_input().x>0.7
	axis(JOY_AXIS_LEFT_X,0.19)
	checks.radial_hysteresis=g.movement_input().x>0.0
	axis(JOY_AXIS_LEFT_X,0.16)
	checks.radial_hysteresis=checks.radial_hysteresis and g.movement_input().is_zero_approx()
	g.fire_cd=0
	var before:int=g.pistol_ammo
	var yaw_before:float=g.yaw
	axis(JOY_AXIS_RIGHT_X,0.9)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.9)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	g._process(1.0/60.0)
	checks.quick_trigger_shoulder=g.pistol_ammo==before-1 and g.yaw<yaw_before
	button(JOY_BUTTON_BACK,true)
	button(JOY_BUTTON_BACK,false)
	checks.mic_toggle=not g.top_down and g.pause_panel.mic_muted and g.pause_panel.mic_button.text=="MUTED"
	axis(JOY_AXIS_RIGHT_X,0.9)
	checks.aim_live_after_mic=not g.gamepad.aim_vector().is_zero_approx()
	axis(JOY_AXIS_RIGHT_X,0.0)
	var yaw_mic:float=g.yaw
	axis(JOY_AXIS_RIGHT_X,0.9)
	g._process(1.0/60.0)
	checks.shoulder_aim=g.yaw<yaw_mic and not g.top_down
	button(JOY_BUTTON_A,true)
	button(JOY_BUTTON_A,false)
	checks.dash=g.player_dash.active_left>0
	g.rifle_ammo=5
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	checks.cycle=g.using_rifle
	axis(JOY_AXIS_TRIGGER_RIGHT,0.9)
	button(JOY_BUTTON_START,true)
	button(JOY_BUTTON_START,false)
	checks.paused_and_safe=paused and not g.gamepad.trigger and not g.gamepad.pending
	button(JOY_BUTTON_START,true)
	button(JOY_BUTTON_START,false)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.89)
	checks.no_held_trigger_after_pause=not g.gamepad.trigger and not g.gamepad.pending
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.89)
	checks.trigger_rearms=g.gamepad.trigger
	g._gamepad_connection(2,false)
	checks.disconnect_safe=not g.gamepad.trigger and not g.gamepad.pending and g.movement_input().is_zero_approx()
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	await frames(3)
	g=current_scene
	g.set_process(false)
	g.set_camera_mode(true)
	g.set_night_low_angle(true)
	axis(JOY_AXIS_RIGHT_X,0.9)
	axis(JOY_AXIS_RIGHT_Y,-0.9)
	g._process(1.0/60.0)
	var night=load("res://levels/night_district_camera.gd")
	checks.night_projection=absf(angle_difference(g.yaw,night.aim_yaw(Vector2(1,-1),true)))<0.02
	print("GAMEPAD_QA ",JSON.stringify(checks))
	quit(0 if not checks.values().has(false) else 1)
