extends Control
## Host receipt only; never advance or interpolate a local timer.
var fraction:=0.0
func show_progress(active:bool,progress:float)->void:
	fraction=clampf(progress,0.0,1.0)
	visible=active
	queue_redraw()
func _draw()->void:
	var center:=size*0.5
	draw_circle(center,42.0,Color("#101927df"))
	draw_arc(center,37.0,0.0,TAU,64,Color("#5a6782"),5.0,true)
	if fraction>0.0:
		draw_arc(center,37.0,-PI*0.5,TAU*fraction-PI*0.5,64,Color("#91d9fd"),5.0,true)
	var font:=ThemeDB.fallback_font
	var message:="REVIVING"
	var width:=font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	draw_string(font,center+Vector2(-width*0.5,4),message,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
