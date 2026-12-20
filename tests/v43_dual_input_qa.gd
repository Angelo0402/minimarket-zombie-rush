extends SceneTree
var g
var flags:Dictionary={}
func _initialize()->void: call_deferred("run")
func axis(id:int,a:JoyAxis,value:float)->void:
	var e:=InputEventJoypadMotion.new()
	e.device=id
	e.axis=a
	e.axis_value=value
	root.push_input(e,true)
func touch(id:int,position:Vector2,press:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=position
	e.pressed=press
	root.push_input(e,true)
func drag(id:int,position:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=position
	root.push_input(e,true)
func run()->void:
	root.size=Vector2i(1560,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)
	g.set_camera_mode(false)
	axis(4,JOY_AXIS_LEFT_X,.85)
	axis(7,JOY_AXIS_LEFT_X,-.95)
	flags.other_device_does_not_replace=g.movement_input().x>0.7
	var left:=Vector2(190,450)
	touch(2,left,true)
	drag(2,left+Vector2(-78,0))
	flags.touch_wins_temporarily=g.movement_input().x<-.7
	touch(2,left,false)
	flags.release_restores_pad_motion=g.movement_input().x>.7
	axis(4,JOY_AXIS_LEFT_X,0.)
	axis(4,JOY_AXIS_TRIGGER_RIGHT,.88)
	axis(4,JOY_AXIS_TRIGGER_RIGHT,0.)
	g.set_camera_mode(true)
	var ammo:int=g.pistol_ammo
	g._process(1./60.)
	flags.queued_trigger_cannot_fire_on_camera_switch=g.pistol_ammo==ammo and not g.gamepad.pending
	print("DUAL_INPUT_QA ",JSON.stringify(flags))
	quit(1 if flags.values().has(false) else 0)
