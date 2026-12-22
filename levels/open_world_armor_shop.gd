extends Node
## Street-facing vest on the minimarket wall, west of its door.
const CENTER:=Vector3(-2.5,1.43,9.24)
var game:Node3D
var action:Button
var touch_index:=-1

func setup(host:Node3D)->void:
	game=host
	name="MarketArmorShop"
	host.add_child(self)
	var rack:=Node3D.new()
	rack.name="WallVest"
	host.add_child(rack)
	rack.position=CENTER
	var steel:Material=host.mat(Color("#39434e"))
	var blue:Material=host.mat(Color("#184981"))
	var trim:Material=host.mat(Color("#4d85ae"))
	var web:Material=host.mat(Color("#232931"))
	host.box(rack,Vector3.ZERO,Vector3(.94,1.1,.10),steel)
	host.box(rack,Vector3(0,-.07,.11),Vector3(.57,.60,.12),blue)
	for side in [-1.,1.]:
		host.box(rack,Vector3(side*.21,.28,.11),Vector3(.14,.27,.11),web)
		host.box(rack,Vector3(side*.19,-.2,.21),Vector3(.15,.18,.085),trim)
	host.box(rack,Vector3(0,.07,.19),Vector3(.43,.18,.055),trim)
	host.box(rack,Vector3(0,-.35,.18),Vector3(.55,.055,.04),web)
	action=Button.new()
	action.name="ArmorPurchaseAction"
	action.text="BUY ARMOR  $30"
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
	action.visible=in_range() and game.armor_points<40

func in_range()->bool:
	if not is_instance_valid(game.player) or game.intro_playing or game.changing_map or game.resetting_run or game.chapter_transfer_active or get_tree().paused or game.health<=0: return false
	if is_instance_valid(game.tower_lift) and (game.tower_lift.riding or game.tower_lift.upstairs): return false
	var p:Vector3=game.player.position
	return absf(p.x-CENTER.x)<.84 and p.z>9.4 and p.z<10.95 and absf(p.y)<.7

func purchase()->bool:
	if not in_range(): return false
	var bought:bool=game.buy_solo_armor()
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

