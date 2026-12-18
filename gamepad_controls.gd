extends RefCounted
## Runtime controller intent only. The game retains its touch and mouse owners.
const ENGAGE:=0.22
const RELEASE:=0.17
const TRIGGER_ON:=0.58
const TRIGGER_OFF:=0.40
var device:=-1
var raw_move:=Vector2.ZERO
var raw_aim:=Vector2.ZERO
var move_live:=false
var aim_live:=false
var wait_move:=false
var wait_aim:=false
var wait_trigger:=false
var raw_trigger:=0.0
var trigger:=false
var pending:=false
var button_down:Dictionary={}

func reset()->void:
	wait_move=wait_move or raw_move.length()>=RELEASE
	wait_aim=wait_aim or raw_aim.length()>=RELEASE
	wait_trigger=wait_trigger or raw_trigger>TRIGGER_OFF
	raw_move=Vector2.ZERO
	raw_aim=Vector2.ZERO
	raw_trigger=0.0
	move_live=false
	aim_live=false
	trigger=false
	pending=false

func disconnect_device(id:int)->bool:
	if id!=device:
		return false
	reset()
	device=-1
	button_down.clear()
	wait_move=false
	wait_aim=false
	wait_trigger=false
	return true

func scaled(v:Vector2,live:bool)->Vector2:
	if not live:
		return Vector2.ZERO
	return v.normalized()*clampf((v.length()-RELEASE)/(1.0-RELEASE),0.0,1.0)

func move_vector()->Vector2:
	return scaled(raw_move,move_live)

func aim_vector()->Vector2:
	return scaled(raw_aim,aim_live)

func handle(event:InputEvent)->String:
	if event is InputEventJoypadButton:
		var action:String={JOY_BUTTON_BACK:"camera",JOY_BUTTON_A:"dash",JOY_BUTTON_RIGHT_SHOULDER:"cycle"}.get(event.button_index,"")
		if action.is_empty() or (device>=0 and event.device!=device):
			return ""
		if event.pressed and not button_down.has(event.button_index):
			device=event.device
			button_down[event.button_index]=true
			return action
		if not event.pressed:
			button_down.erase(event.button_index)
		return "handled"
	if not event is InputEventJoypadMotion or (device>=0 and event.device!=device):
		return ""
	if not is_finite(event.axis_value):
		return ""
	var value:=clampf(event.axis_value,-1.0,1.0)
	if device<0:
		if absf(value)<ENGAGE:
			return ""
		if event.axis==JOY_AXIS_TRIGGER_RIGHT and value<TRIGGER_ON:
			return ""
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y,JOY_AXIS_TRIGGER_RIGHT]:
			return ""
		device=event.device
	match event.axis:
		JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y:
			raw_move[event.axis-JOY_AXIS_LEFT_X]=value
			if raw_move.length()<RELEASE:
				wait_move=false
			move_live=not wait_move and raw_move.length()>=(RELEASE if move_live else ENGAGE)
		JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y:
			raw_aim[event.axis-JOY_AXIS_RIGHT_X]=value
			if raw_aim.length()<RELEASE:
				wait_aim=false
			aim_live=not wait_aim and raw_aim.length()>=(RELEASE if aim_live else ENGAGE)
		JOY_AXIS_TRIGGER_RIGHT:
			raw_trigger=value
			if value<=TRIGGER_OFF:
				wait_trigger=false
			var live:=not wait_trigger and value>(TRIGGER_OFF if trigger else TRIGGER_ON)
			if live and not trigger:
				pending=true
			trigger=live
		_:
			return ""
	return "handled"

