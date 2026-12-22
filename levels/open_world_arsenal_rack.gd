extends Node
## Street-facing display uses the held burst rifle mesh and native one-time purchase.
const CENTER:=Vector3(-5.8,1.4,9.30)
var game:Node3D
var action:Button
var touch_index:=-1

func setup(host:Node3D)->void:
	game=host
	name="MarketArsenalRack"
	host.add_child(self)
	var rack:=Node3D.new()
	rack.name="WallBurstRifle"
	host.add_child(rack)
	rack.position=CENTER
	var steel:Material=host.mat(Color("#283645"))
	host.box(rack,Vector3.ZERO,Vector3(1.45,.78,.10),steel)
	for x in [-.32,.32]:
		host.box(rack,Vector3(x,-.15,.10),Vector3(.06,.20,.17),steel)
	var display:=Node3D.new()
	display.name="DisplayBurstRifle"
	rack.add_child(display)
	display.position=Vector3(0,0,.20)
	display.rotation=Vector3(0,PI/2,0)
	preload("res://levels/arsenal_models.gd").build(host,display,"burst_rifle")
	for mesh in rack.find_children("*","GeometryInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Only the contextual HUD button has text; the model has no world-space label.
	action=Button.new()
	action.name="BurstRiflePurchaseAction"
	action.text="BUY BURST RIFLE  $35"
	action.focus_mode=Control.FOCUS_NONE
	action.mouse_filter=Control.MOUSE_FILTER_IGNORE # Raw input owns the complete gesture.
	host.ui.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left=-108
	action.offset_right=108
	action.offset_top=-141
	action.offset_bottom=-85
	action.hide()

func _process(_dt:float)->void:
	action.visible=in_range() and not game.upgrades.has("burst_rifle")

func in_range()->bool:
	if not is_instance_valid(game.player) or game.intro_playing or game.changing_map or game.resetting_run or game.chapter_transfer_active or get_tree().paused or game.health<=0: return false
	if is_instance_valid(game.tower_lift) and (game.tower_lift.riding or game.tower_lift.upstairs): return false
	var p:Vector3=game.player.position
	return cos(game.yaw)>.5 and absf(p.x-CENTER.x)<.84 and p.z>9.4 and p.z<10.95 and absf(p.y)<.7

func purchase()->bool:
	if not in_range(): return false
	var bought:bool=game.buy_upgrade("burst_rifle")
	if bought: action.hide()
	return bought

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

