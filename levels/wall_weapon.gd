extends Node3D
# Wall weapon 3D (PRUEBA): model on wall, no letters on object.
# Prompt/price only in HUD button. Buy reuses game.buy_upgrade (debit once).
const ArsenalModels=preload("res://levels/arsenal_models.gd")
const Arsenal=preload("res://arsenal_weapons.gd")
var game
var key:="smg"
var front_only:=false
var near_button:Button
var mount:Node3D

func _ready()->void:
	# backplate + rim, emissive color only, no Label3D, no new light
	game.box(self,Vector3(0,1.55,0),Vector3(1.35,0.85,0.08),game.mat(Color("#1c2b3a"),0.7,0.12))
	game.box(self,Vector3(0,1.99,0.02),Vector3(1.35,0.06,0.05),game.arcade_glow(Color("#39baa9")))
	game.box(self,Vector3(0,1.11,0.02),Vector3(1.35,0.06,0.05),game.arcade_glow(Color("#39baa9")))
	mount=Node3D.new()
	mount.position=Vector3(0,1.55,0.28)
	mount.rotation.y=PI/2.0
	mount.scale=Vector3.ONE*0.82 # Wall display only; 0.50 m across in world space.
	add_child(mount)
	ArsenalModels.build(game,mount,key)
	for n in find_children("*","MeshInstance3D",true,false):
		(n as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near_button=Button.new()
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
	if front_only and game.player.position.z<position.z+.30:return false
	return game.health > 0 and game.player.position.distance_to(position+Vector3(0,0,0.6))<2.3

func _process(_dt:float)->void:
	var show:bool=in_range() and not game.intro_playing
	near_button.visible=show
	if show:
		near_button.text="SMG OWNED" if owned() else ("BUY SMG $%d"%price() if game.money>=price() else "SMG $%d"%price())

func pointer_block(e:InputEvent)->bool:
	return near_button.visible and (e is InputEventScreenTouch or e is InputEventMouseButton) and near_button.get_global_rect().has_point(e.position)

func interact()->void:
	if not in_range() or owned():
		return
	if game.buy_upgrade(key):
		game.announce("SMG EQUIPPED")
