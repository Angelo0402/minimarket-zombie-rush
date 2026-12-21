extends Node
## Presentation/transport only. The game keeps ownership of its live run.
const STREET := Vector3(14.5,0,84)
const ARCADE := Vector3(57.2,0,84)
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
	return is_instance_valid(game) and is_instance_valid(game.player) and not riding and not game.intro_playing and not game.changing_map and not game.resetting_run and not get_tree().paused and game.health>0 and game.player.position.distance_to(ARCADE if upstairs else STREET)<1.2

func _process(_dt:float)->void:
	action.visible=in_range()
	action.text="1  •  STREET" if upstairs else "2  •  ARCADE LANDING"

func request()->bool:
	if not in_range(): return false
	riding=true
	game.reset_controls()
	if is_instance_valid(game.fx):
		game.fx.end_flame()
	if is_instance_valid(game.flame_sound):
		game.flame_sound.stop()
	action.hide()
	caption.text="FLOOR 1  •  STREET" if upstairs else "FLOOR 2  •  ARCADE LANDING"
	curtain.modulate.a=0
	curtain.show()
	var tween:=create_tween()
	tween.tween_property(curtain,"modulate:a",1.0,.2)
	tween.tween_callback(_arrive)
	tween.tween_interval(.25)
	tween.tween_property(curtain,"modulate:a",0.,.20)
	tween.tween_callback(_finish)
	return true

func _arrive()->void:
	upstairs=not upstairs
	game.player.position=ARCADE if upstairs else STREET
	game.tower_landing.visible=upstairs
	game.yaw=-PI*0.5 if upstairs else PI*0.5
	game.player.rotation.y=game.yaw
	game.move_camera()

func _finish()->void:
	game.reset_controls()
	curtain.hide()
	riding=false
