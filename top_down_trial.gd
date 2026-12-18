extends RefCounted
const CAMERA_OFFSET:=Vector3(0,18.0,12.0)
const VIEW_HEIGHT:=14.1
const AIM_THRESHOLD:=0.17
const FIRE_START:=0.82
const FIRE_STOP:=0.65
const RADIUS:=75.0
var anchor:=Vector2.ZERO
var drag:=Vector2.ZERO
var engaged:=false

func begin(at:Vector2)->void:
	anchor=at
	drag=Vector2.ZERO
	engaged=false

func reset()->void:
	drag=Vector2.ZERO
	engaged=false

func steer(at:Vector2)->bool:
	var delta:=at-anchor
	drag=(delta/RADIUS).limit_length()
	var was:=engaged
	var strength:=drag.length()
	engaged=strength>=FIRE_START or (engaged and strength>=FIRE_STOP)
	return engaged and not was

func aim_yaw()->float:
	return atan2(-drag.x,-drag.y)

static func configure_camera(camera:Camera3D)->void:
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=VIEW_HEIGHT

static func frame(camera:Camera3D,character:Node3D,facing:float)->void:
	var center:=character.global_position+Vector3(0,0.52,-2.5)
	camera.global_position=center+CAMERA_OFFSET
	camera.look_at(center,Vector3.UP)
	character.rotation.y=facing

func paint_pad(ui:Control)->void:
	var accent:=Color("#ffbb75") if engaged else Color("#d4e4f9")
	ui.draw_circle(anchor,RADIUS,Color(0.035,0.09,0.17,0.56))
	ui.draw_arc(anchor,RADIUS,0,TAU,48,Color(accent,0.78),3.0,true)
	ui.draw_arc(anchor,RADIUS*FIRE_START,0,TAU,48,Color(accent,0.38),1.5,true)
	ui.draw_circle(anchor+drag*48.0,23,Color(accent,0.85))

static func paint_aim(ui:Control, camera:Camera3D, a:Vector3,b:Vector3, firing:bool)->void:
	if camera.is_position_behind(a) or camera.is_position_behind(b):
		return
	var start:=camera.unproject_position(a)
	var finish:=camera.unproject_position(b)
	var col:=Color(1.0,0.73,0.42,0.90) if firing else Color(0.73,0.96,1.0,0.78)
	ui.draw_line(start,finish,Color(0.04,0.06,0.10,0.62),5.0,true)
	ui.draw_line(start,finish,col,2.0,true)
	ui.draw_circle(finish,3.5,col,true)
