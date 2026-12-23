extends Node
## Presentation/transport only. The game keeps ownership of its live run.
const STREET := Vector3(14.5,0,84)
const ARCADE := Vector3(57.2,0,84)
const Combat:=preload("res://levels/open_world_tower_combat.gd")
# Interaction regions follow the visible door panels, not just the arrival points.
const STREET_PANEL := Rect2(13.30,82.60,2.15,2.80)
const ARCADE_PANEL := Rect2(55.40,82.60,2.90,2.80)
var game:Node3D
var riding:=false
var upstairs:=false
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
	action.pressed.connect(request)
	g.ui.add_child(curtain)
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

func _at_panel()->bool:
	var p:Vector3=game.player.position
	var panel:Rect2=ARCADE_PANEL if upstairs else STREET_PANEL
	return absf(p.y)<1.2 and panel.has_point(Vector2(p.x,p.z))

func _process(_dt:float)->void:
	var show_action:=in_range()
	if show_action and not action.visible:
		action.move_to_front()
	action.visible=show_action
	action.text="1  •  STREET" if upstairs else "2  •  ARCADE LANDING"

func request()->bool:
	if not in_range(): return false
	var destination_upstairs:=not upstairs
	riding=true
	game.reset_controls()
	game.tower_clear_shots()
	if is_instance_valid(game.fx):
		game.fx.end_flame()
	if is_instance_valid(game.flame_sound):
		game.flame_sound.stop()
	action.hide()
	caption.text="FLOOR 2  •  ARCADE LANDING" if destination_upstairs else "FLOOR 1  •  STREET"
	curtain.modulate.a=0
	curtain.show()
	var tween:=create_tween()
	tween.tween_property(curtain,"modulate:a",1.0,.2)
	tween.tween_callback(_arrive.bind(destination_upstairs))
	tween.tween_interval(.25)
	tween.tween_property(curtain,"modulate:a",0.,.20)
	tween.tween_callback(_finish)
	return true

func _arrive(destination_upstairs:bool)->void:
	if not riding or upstairs==destination_upstairs: return
	upstairs=destination_upstairs
	game.player.position=ARCADE if upstairs else STREET
	game.tower_landing.visible=upstairs
	game.yaw=-PI*0.5 if upstairs else PI*0.5
	game.player.rotation.y=game.yaw
	game.move_camera()
	Combat.transfer(game,destination_upstairs)

func _finish()->void:
	game.reset_controls()
	curtain.hide()
	riding=false
