extends Node
## Presentation/transport only. The game keeps ownership of its live run.
const STREET := Vector3(14.5,0,84)
const ARCADE := Vector3(57.2,0,84)
const BOILER_ID:=6
const METRO_ID:=7
const METRO_STREET:=Vector3(-10,0,108.4)
const METRO_RETURN:=Vector3(-9.1,0,108.4)
const METRO_ENTRY:=Vector3(122.5,0,95.8)
const YARD_PANEL:=Rect2(24.30,140.95,2.40,2.65)
const BOILER_PANEL:=Rect2(91.30,94.65,2.40,1.95)
const YARD_RETURN:=Vector3(25.5,0,141.35)
const BOILER_ENTRY:=Vector3(92.5,0,95.8)
const Combat:=preload("res://levels/open_world_tower_combat.gd")
# Interaction regions follow the visible door panels, not just the arrival points.
const STREET_PANEL := Rect2(13.30,82.60,2.15,2.80)
const ARCADE_PANEL := Rect2(55.40,82.60,2.90,2.80)
var game:Node3D
var riding:=false
const NAMES:=["","STREET","NEON ARCADE","FLOOR 3","FLOOR 4","ROOFTOP"]
var floor:int=1
var upstairs:bool:
	get: return floor>1
const PANEL_EXIT_MARGIN:=0.20
var _panel_exit_margin:=0.0
var selecting:=false
var trip:=0
var selector:=ColorRect.new()
var choices:Array[Button]=[]
var action:=Button.new()
var curtain:=ColorRect.new()
var caption:=Label.new()

func setup(g:Node3D)->void:
	game=g
	g.add_child(self)
	action.name="TowerLiftAction"
	g.ui.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left=-95
	action.offset_right=95
	action.offset_top=-140
	action.offset_bottom=-86
	action.focus_mode=Control.FOCUS_NONE
	action.z_index=49
	action.mouse_filter=Control.MOUSE_FILTER_STOP
	action.pressed.connect(open_selector)
	var overlay:=CanvasLayer.new()
	overlay.name="TowerLiftOverlay"
	overlay.layer=10
	add_child(overlay)
	_setup_selector(overlay)
	overlay.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color=Color("#10202b")
	curtain.mouse_filter=Control.MOUSE_FILTER_STOP
	curtain.z_index=50
	curtain.hide()
	curtain.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_process(0)

func in_range()->bool:
	return is_instance_valid(game) and is_instance_valid(game.player) and not riding and not game.intro_playing and not game.changing_map and not game.resetting_run and not get_tree().paused and game.health>0 and _at_panel()

func _portal_destination()->int:
	if not is_instance_valid(game) or not is_instance_valid(game.player):return 0
	var p:Vector3=game.player.position
	if absf(p.y)>=1.2:return 0
	var point:=Vector2(p.x,p.z)
	if floor==1:
		if YARD_PANEL.grow(_panel_exit_margin).has_point(point):return BOILER_ID
		if point.distance_squared_to(Vector2(METRO_STREET.x,METRO_STREET.z))<=pow(1.15+_panel_exit_margin,2):return METRO_ID
	elif floor==BOILER_ID and BOILER_PANEL.grow(_panel_exit_margin).has_point(point):return 1
	elif floor==METRO_ID and point.distance_squared_to(Vector2(METRO_ENTRY.x,METRO_ENTRY.z))<=pow(1.15+_panel_exit_margin,2):return 1
	return 0

func _at_portal()->bool:return _portal_destination()!=0

func _at_panel()->bool:
	if _at_portal():return true
	if floor>=BOILER_ID:return false
	var p:Vector3=game.player.position
	var panel:Rect2=ARCADE_PANEL if upstairs else STREET_PANEL
	return absf(p.y)<1.2 and panel.grow(_panel_exit_margin).has_point(Vector2(p.x,p.z))

func _process(_dt:float)->void:
	var near_panel:=in_range()
	# A visible prompt survives small movements back across its entry edge.
	# Clear the latch on leaving or when interactions are unavailable.
	_panel_exit_margin=PANEL_EXIT_MARGIN if near_panel else 0.0
	if selecting and not near_panel: cancel_selector()
	var show_action:=near_panel and not selecting
	if show_action and not action.visible:
		action.move_to_front()
	action.visible=show_action
	var is_portal:=show_action and _at_portal()
	var half_width:=134. if is_portal else 95.
	if action.offset_right!=half_width:
		action.offset_left=-half_width
		action.offset_right=half_width
	if is_portal:
		if floor==METRO_ID:action.text="EXIT  •  NORTH STREET"
		elif _portal_destination()==METRO_ID:action.text="ENTER  •  METRO STATION"
		else:action.text="EXIT  •  SERVICE YARD" if floor==BOILER_ID else "ENTER  •  BOILER TUNNELS"
	else:
		action.text="ELEVATOR  •  FLOOR %d"%floor

func _setup_selector(ui:Node)->void:
	ui.add_child(selector)
	selector.name="TowerFloorSelector"
	selector.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	selector.color=Color("#101a22ef")
	selector.mouse_filter=Control.MOUSE_FILTER_STOP
	selector.z_index=50
	var center:=CenterContainer.new()
	selector.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:=VBoxContainer.new()
	center.add_child(column)
	for n in range(1,6):
		var b:=Button.new()
		b.custom_minimum_size=Vector2(248,44)
		b.name="Floor%d"%n
		b.text="%d  •  %s"%[n,NAMES[n]]
		b.pressed.connect(request_floor.bind(n))
		column.add_child(b)
		choices.append(b)
	var cancel:=Button.new()
	cancel.name="Cancel"
	cancel.text="CANCEL"
	cancel.custom_minimum_size=Vector2(248,44)
	cancel.pressed.connect(cancel_selector)
	column.add_child(cancel)
	selector.hide()

func open_selector()->bool:
	if selecting or not in_range(): return false
	if _at_portal():return request_portal()
	selecting=true
	game.reset_controls()
	if is_instance_valid(game.fx): game.fx.end_flame()
	if is_instance_valid(game.flame_sound): game.flame_sound.stop()
	for i in choices.size():
		choices[i].disabled=i+1==floor
	action.hide()
	selector.show()
	return true

func open_picker()->bool:
	return open_selector()

func cancel_picker()->void:
	cancel_selector()

func cancel_selector()->void:
	if not selecting: return
	selecting=false
	selector.hide()
	game.reset_controls()

func request()->bool:
	return request_portal() if _at_portal() else request_floor(1 if upstairs else 2)

func request_portal()->bool:
	if selecting or not in_range() or not _at_portal():return false
	return _begin_trip(_portal_destination())

func request_floor(dest:int)->bool:
	if dest<1 or dest>5 or dest==floor or not in_range() or _at_portal() or floor>=BOILER_ID:return false
	return _begin_trip(dest)

func _begin_trip(dest:int)->bool:
	cancel_selector()
	riding=true
	trip+=1
	game.reset_controls()
	game.tower_clear_shots()
	if is_instance_valid(game.fx): game.fx.end_flame()
	if is_instance_valid(game.flame_sound): game.flame_sound.stop()
	action.hide()
	if dest==METRO_ID:caption.text="METRO STATION"
	elif floor==METRO_ID:caption.text="NORTH STREET"
	elif dest==BOILER_ID:caption.text="BOILER TUNNELS"
	elif floor==BOILER_ID:caption.text="SERVICE YARD"
	else:caption.text="%d  •  %s"%[dest,NAMES[dest]]
	curtain.modulate.a=0
	curtain.show()
	var tween:=create_tween()
	tween.tween_property(curtain,"modulate:a",1.0,.2)
	tween.tween_callback(_arrive.bind(floor,dest,trip))
	tween.tween_interval(.25)
	tween.tween_property(curtain,"modulate:a",0.,.20)
	tween.tween_callback(_finish.bind(trip))
	return true

func _arrive(origin:Variant,dest:int=-1,token:int=-1)->void:
	if not riding or trip!=token or floor!=origin: return
	floor=dest
	if dest==METRO_ID:game.player.position=METRO_ENTRY
	elif origin==METRO_ID:game.player.position=METRO_RETURN
	elif dest==BOILER_ID:game.player.position=BOILER_ENTRY
	elif origin==BOILER_ID:game.player.position=YARD_RETURN
	else:game.player.position=ARCADE if upstairs else STREET
	game.show_tower_floor(floor)
	game.yaw=0.0 if dest==BOILER_ID or origin==BOILER_ID else (-PI*.5 if upstairs else PI*.5)
	if dest==METRO_ID:game.yaw=0.0 # Look into the station, toward -Z.
	elif origin==METRO_ID:game.yaw=-PI*.5 # Return looking east, away from the entrance.
	game.player.rotation.y=game.yaw
	game.move_camera()
	Combat.transfer_floor(game,origin,dest)

func _finish(token:int)->void:
	if not riding or trip!=token:return
	game.reset_controls()
	curtain.hide()
	riding=false
