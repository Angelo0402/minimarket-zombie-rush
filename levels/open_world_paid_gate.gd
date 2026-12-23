extends Node
## Solo North Street optional entrance. One wallet transaction per run.
const Art:=preload("res://levels/open_world_paid_gate_art.gd")
const PRICE:=40
const CENTER:=Vector3(-8.43,0,90.25)
const PANEL:=AABB(Vector3(-8.52,0,89.0),Vector3(.18,2.25,2.50))
const BACK:=AABB(Vector3(-15.44,0,89.0),Vector3(.18,2.30,2.50))
const MARGIN:=.32
var game:Node3D
var purchased:=false
var open_clear:=false
var action:Button
var panel:Node3D
var touch_index:=-1

func setup(host:Node3D)->void:
	game=host
	name="NorthPaidGate"
	host.add_child(self)
	host.map_boxes.append(PANEL)
	host.map_boxes.append(BACK)
	panel=Art.build(host,CENTER)
	action=Button.new()
	action.name="NorthPaidGateAction"
	action.text="OPEN SERVICE DOOR  $%d"%PRICE
	action.focus_mode=Control.FOCUS_NONE
	host.ui.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left=-136
	action.offset_right=136
	action.offset_top=-141
	action.offset_bottom=-85
	action.pressed.connect(purchase)
	action.hide()

func _process(_dt:float)->void:
	action.visible=in_range()

func in_range()->bool:
	if purchased or not is_instance_valid(game.player) or game.intro_playing or game.changing_map or game.resetting_run or game.chapter_transfer_active or get_tree().paused or game.health<=0:
		return false
	if is_instance_valid(game.tower_lift) and (game.tower_lift.riding or game.tower_lift.upstairs):
		return false
	var p:Vector3=game.player.position
	return p.x>=CENTER.x+.27 and p.x<=CENTER.x+1.70 and absf(p.z-CENTER.z)<=.97 and absf(p.y)<.7

func purchase()->bool:
	if game.has_method("coop_is_guest") and game.coop_is_guest():
		if in_range(): game.coop_request("door:north_service")
		return true
	if not in_range(): return false
	if game.money<PRICE:
		game.announce("NEED $%d"%PRICE,1.1)
		return false
	purchased=true
	game.money-=PRICE
	action.hide()
	game.refresh()
	var motion:=create_tween()
	motion.tween_property(panel,"position:y",2.35,.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_callback(_clear_panel)
	return true

func coop_apply_open() -> void:
	if purchased: return
	purchased=true; action.hide()
	var motion:=create_tween()
	motion.tween_property(panel,"position:y",2.35,.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_callback(_clear_panel)
func _clear_panel()->void:
	game.map_boxes.erase(PANEL)
	panel.hide()
	open_clear=true

func handle(e:InputEvent)->bool:
	if e is InputEventScreenTouch and e.index==touch_index and not e.pressed:
		touch_index=-1
		return true
	if e is InputEventScreenDrag and e.index==touch_index:
		return true
	if not in_range():
		return false
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode==KEY_E or e.keycode==KEY_E):
		purchase()
		return true
	if e is InputEventScreenTouch and e.pressed and action.visible and action.get_global_rect().has_point(e.position):
		if e.index==game.touch_id or e.index==game.look_id or e.index==game.shoot_touch:
			return false
		touch_index=e.index
		purchase()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and action.visible and action.get_global_rect().has_point(e.position):
		if e.device!=InputEvent.DEVICE_ID_EMULATION:
			purchase()
		return true
	return false

static func blocks(box:AABB,p:Vector3)->bool:
	return p.x>box.position.x-MARGIN and p.x<box.end.x+MARGIN and p.z>box.position.z-MARGIN and p.z<box.end.z+MARGIN

func blocks_walk(p:Vector3)->bool:
	return blocks(BACK,p) or (not open_clear and blocks(PANEL,p))
