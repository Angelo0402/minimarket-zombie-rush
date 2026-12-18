extends Control

var game
var direction:=Vector2.ZERO
var showing:=false

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _process(_dt:float)->void:
	var next:=locate()
	var active:=not next.is_zero_approx()
	if active==showing and next.is_equal_approx(direction):
		return
	showing=active
	direction=next
	queue_redraw()

func locate()->Vector2:
	if not is_instance_valid(game) or not game.wave_mode or not is_visible_in_tree():
		return Vector2.ZERO
	if get_tree().paused or game.intro_playing or game.changing_map or game.resetting_run or game.wave_cleared or game.health<=0:
		return Vector2.ZERO
	if game.wave_actors.size()!=1 or not game.wave_queue.is_empty():
		return Vector2.ZERO
	var target:Node3D=game.wave_actors[0]
	var camera:Camera3D=game.camera
	if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.is_visible_in_tree() or int(target.get_meta("hp",1))<=0 or not is_instance_valid(camera):
		return Vector2.ZERO
	var rect:=get_viewport().get_visible_rect()
	# Projection only. A walker behind cover but inside the frame doesn't get a marker.
	for h in [0.50,0.93,1.43]:
		var check:Vector3=target.global_position+Vector3.UP*float(h)*target.scale.y
		if not camera.is_position_behind(check) and rect.has_point(camera.unproject_position(check)):
			return Vector2.ZERO
	var at:Vector3=target.global_position+Vector3.UP*0.93*target.scale.y
	var local:=camera.to_local(at)
	if local.z>=0.0:
		# Behind the camera: lean to the correct side; dead-center points down.
		return Vector2(local.x,maxf(0.1,local.z)).normalized()
	return (camera.unproject_position(at)-rect.get_center()).normalized()

func _draw()->void:
	if not showing:
		return
	var midpoint:=size*0.5+Vector2(direction.x*97.0,direction.y*70.0)
	var side:=Vector2(-direction.y,direction.x)
	var points:=PackedVector2Array([midpoint+direction*13.0,midpoint-direction*7.0+side*6.5,midpoint-direction*3.0,midpoint-direction*7.0-side*6.5])
	var border:=PackedVector2Array(points)
	border.append(points[0])
	draw_polyline(border,Color("#182635ed"),4.0,true)
	draw_colored_polygon(points,Color("#ffe29c"))
