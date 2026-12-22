extends Node
## Service Yard wall-mounted upgrade bench. Only the host owns purchases.
const CENTER:=Vector3(33.64,1.2,136.2)
var game:Node3D
var action:Button
var touch_index:=-1

func setup(host:Node3D)->void:
	game=host
	name="GarageStation"
	host.add_child(self)
	var rack:=Node3D.new()
	rack.name="GarageWorkbench"
	host.add_child(rack)
	rack.position=CENTER
	var steel:Material=host.mat(Color("#303b4b"))
	var amber:Material=host.mat(Color("#dc9842"))
	var slate:Material=host.mat(Color("#596875"))
	host.box(rack,Vector3.ZERO,Vector3(.13,1.32,1.75),steel)
	host.box(rack,Vector3(-.14,-.29,0),Vector3(.24,.11,1.75),slate)
	host.box(rack,Vector3(-.09,.25,-.32),Vector3(.08,.44,.58),slate)
	host.box(rack,Vector3(-.14,.25,-.32),Vector3(.03,.31,.44),host.arcade_glow(Color("#69b6c0")))
	for j in 3:
		host.box(rack,Vector3(-.12,.28,.12+.18*j),Vector3(.09,.28,.09),amber)
	for mesh in rack.find_children("*","GeometryInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Only the contextual HUD button has text; the model has no world-space label.
	action=Button.new()
	action.name="GarageUpgradeAction"
	action.text="UPGRADE WEAPON  $50"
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
	action.visible=game.can_offer_garage_upgrade()
	if action.visible:
		action.disabled=not game.can_buy_garage_upgrade()

func in_range()->bool:
	if not is_instance_valid(game.player) or game.intro_playing or game.changing_map or game.resetting_run or game.chapter_transfer_active or get_tree().paused or game.health<=0: return false
	if is_instance_valid(game.tower_lift) and (game.tower_lift.riding or game.tower_lift.upstairs): return false
	var p:Vector3=game.player.position
	return -sin(game.yaw)>.5 and p.x>31.45 and p.x<33.43 and absf(p.z-CENTER.z)<1.05 and absf(p.y)<.7

func purchase()->bool:
	if not in_range(): return false
	var bought:bool=game.buy_garage_upgrade()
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

