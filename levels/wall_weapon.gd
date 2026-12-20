extends Node3D
# Wall weapon 3D (PRUEBA): model on wall, no letters on object.
# Prompt/price only in HUD button. Buy reuses game.buy_upgrade (debit once).
const ArsenalModels=preload("res://levels/arsenal_models.gd")
const Arsenal=preload("res://arsenal_weapons.gd")
const POS:=Vector3(3.9,0,9.30)
var game
var key:="smg"
var near_button:Button
var mount:Node3D
var finger:=-1
var suppress_emulation_until:=0

func _ready()->void:
	name="WallSMGRack"
	# Rear bracket roots visibly meet the facade. Weapon is mounted parallel
	# to the wall; small metal rests support it without trapping movement.
	var hardware:Material=game.mat(Color("#445968"),0.50,0.0,0.32)
	for x in [-0.56,0.56]:
		game.box(self,Vector3(float(x),1.54,-0.13),Vector3(0.19,0.50,0.26),hardware)
		game.box(self,Vector3(float(x)*0.73,1.42,0.144),Vector3(0.12,0.12,0.27),hardware)
	# Backplate + rim, emissive color only, no Label3D, no new light.
	game.box(self,Vector3(0,1.55,0),Vector3(1.35,0.85,0.08),game.mat(Color("#1c2b3a"),0.7,0.12))
	game.box(self,Vector3(0,1.99,0.02),Vector3(1.35,0.06,0.05),game.arcade_glow(Color("#39baa9")))
	game.box(self,Vector3(0,1.11,0.02),Vector3(1.35,0.06,0.05),game.arcade_glow(Color("#39baa9")))
	mount=Node3D.new()
	mount.name="WallSMGModel"
	mount.position=Vector3(0,1.55,0.28)
	mount.rotation.y=PI/2.0
	mount.scale=Vector3.ONE*1.35
	add_child(mount)
	ArsenalModels.build(game,mount,key)
	for n in find_children("*","MeshInstance3D",true,false):
		(n as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near_button=Button.new()
	near_button.name="WallSMGAction"
	near_button.focus_mode=Control.FOCUS_NONE
	if is_instance_valid(game.ui):
		game.ui.add_child(near_button)
	else:
		game.call_deferred("_attach_wall_button",near_button)
	near_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	near_button.offset_left=-172
	near_button.offset_right=172
	near_button.offset_top=-153
	near_button.offset_bottom=-97
	near_button.add_theme_font_size_override("font_size",23)
	near_button.pressed.connect(interact)
	near_button.hide()

func price()->int:
	return int(Arsenal.profile(key).get("price",0))

func owned()->bool:
	return game.upgrades.has(key)

func in_range()->bool:
	if not is_instance_valid(game.player) or game.intro_playing or game.changing_map or game.resetting_run or game.day_chapter_active or game.health<=0 or get_tree().paused:
		return false
	var here:Vector3=game.player.global_position
	if here.z<global_position.z+0.28 or here.distance_to(global_position+Vector3(0,0,0.60))>=2.3:
		return false
	var source:=here+Vector3.UP*1.22
	var target:=global_position+Vector3(0,1.36,0.31)
	return int(game.nearest_contact(source,target,true).kind)==0

func _process(_dt:float)->void:
	var show:bool=in_range()
	near_button.visible=show
	if show:
		near_button.disabled=owned()
		near_button.text="SMG OWNED" if owned() else ("BUY SMG $%d"%price() if game.money>=price() else "SMG $%d"%price())

func pointer_block(e:InputEvent)->bool:
	return near_button.visible and (e is InputEventScreenTouch or e is InputEventMouseButton) and near_button.get_global_rect().has_point(e.position)

func handle_touch(e:InputEvent)->bool:
	if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec()<suppress_emulation_until:
		return true
	if e is InputEventScreenDrag and e.index==finger:
		return true
	if not e is InputEventScreenTouch:
		return false
	if not e.pressed and e.index==finger:
		finger=-1
		suppress_emulation_until=Time.get_ticks_msec()+300
		if not e.canceled and pointer_block(e):
			interact()
		return true
	if not e.pressed or e.canceled or not pointer_block(e):
		return false
	if e.index==game.touch_id or e.index==game.look_id or e.index==game.shoot_touch:
		return false
	if finger<0:
		finger=e.index
		suppress_emulation_until=Time.get_ticks_msec()+300
	return true

func interact()->bool:
	if not in_range() or owned():
		return false
	if int(game.money)<price():
		game.announce("NEED $%d" % price(),1.15)
		return false
	if not game.buy_upgrade(key):
		return false
	game.announce("SMG EQUIPPED",1.15)
	return true
