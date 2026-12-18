extends Node3D

const FOCUS_WORLD_PIXEL:=0.007
const FOCUS_MAX_PROJECTED_WIDTH:=208.0
const RARITIES:=["Common","Uncommon","Rare","Ultra"]
const TINTS:={"Common":Color("#b9bdc9"),"Uncommon":Color("#79ee8a"),"Rare":Color("#5eb7ff"),"Ultra":Color("#d281ff")}
var game
var rarity:="Common"
var reward:="pistol"
var opened:=false
var claimed:=false
var focus:Label3D
var lid:Node3D
var loot:Node3D
var near_button:Button
var age:=0.0
var _focus_measured_text:=""
var _focus_half_units:=Vector2.ZERO
var _focus_alpha:=1.0
var _focus_outline_alpha:=1.0

func _ready()->void:
	var saved:Dictionary=get_tree().get_meta("run_checkpoint",{})
	var roll:=randi_range(1,100)
	rarity=String(saved.get("rarity","Common" if roll<=55 else "Uncommon" if roll<=82 else "Rare" if roll<=97 else "Ultra"))
	reward=String(saved.get("reward","rifle" if randi_range(0,2)==2 else "pistol"))
	claimed=bool(saved.get("claimed",false))
	opened=claimed
	var color:Color=TINTS[rarity]
	game.box(self, Vector3(0,0.34,0),Vector3(1.08,0.55,0.75),game.mat(color.darkened(0.59),0.8))
	lid=Node3D.new()
	add_child(lid)
	lid.position=Vector3(0,0.59,-0.34)
	game.box(lid,Vector3(0,0.09,0.34),Vector3(1.1,0.2,0.78),game.mat(color.darkened(0.30),0.63,0.18))
	for x in [-0.46,0.46]:
		game.box(self,Vector3(x,0.49,0.01),Vector3(0.10,0.79,0.79),game.mat(color,0.4,0.26))
	game.box(self,Vector3(0,0.57,0.40),Vector3(0.25,0.25,0.12),game.mat(color,0.38,0.45))
	focus=Label3D.new()
	focus.position=Vector3(0,1.60,0)
	focus.font_size=49
	focus.pixel_size=FOCUS_WORLD_PIXEL
	focus.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	focus.modulate=color
	focus.outline_size=10
	_focus_alpha=focus.modulate.a
	_focus_outline_alpha=focus.outline_modulate.a
	add_child(focus)
	focus.text=("✦  "+rarity.to_upper()+"  ✦" if rarity=="Ultra" else rarity.to_upper())+" CHEST"
	near_button=Button.new()
	near_button.text="OPEN CHEST"
	near_button.add_theme_font_size_override("font_size",23)
	game.ui.add_child(near_button)
	near_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	near_button.offset_left=-172
	near_button.offset_right=172
	near_button.offset_top=-153
	near_button.offset_bottom=-97
	near_button.pressed.connect(interact)
	near_button.hide()
	if claimed:
		lid.rotation.x=-1.17
		focus.text="CHECKPOINT"
	var keep:=saved.duplicate()
	keep["rarity"]=rarity
	keep["reward"]=reward
	get_tree().set_meta("run_checkpoint",keep)

func _process(dt:float)->void:
	age+=dt
	if is_instance_valid(loot):
		loot.rotation.y=age*1.75
		loot.position.y=1.10+sin(age*4.0)*0.15
	near_button.visible=not claimed and game.player.position.distance_to(position)<2.05 and not game.intro_playing
	_present_focus()

func _present_focus()->void:
	# This is a billboard-only safeguard, specific to Night District shoulder.
	# Interaction, button, loot/reward state and the top-down view are unchanged.
	var pixels:=FOCUS_WORLD_PIXEL
	var opacity:=1.0
	if game.night_district and not game.top_down and is_instance_valid(game.camera):
		var cam:Camera3D=game.camera
		var point:=focus.global_position
		if cam.is_position_behind(point):
			opacity=0.0
		else:
			var center:=cam.unproject_position(point)
			var right:=cam.global_basis.x.normalized()
			var per_unit:=center.distance_to(cam.unproject_position(point+right))
			var screen:=cam.get_viewport().get_visible_rect()
			if center.is_finite() and is_finite(per_unit) and per_unit>0.0:
				if _focus_measured_text!=focus.text:
					_focus_measured_text=focus.text
					var font:Font=focus.font if focus.font!=null else ThemeDB.fallback_font
					var lines:=focus.text.split("\n")
					var longest:=0.0
					for line:String in lines:
						longest=maxf(longest,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,focus.font_size).x)
					var line_height:=font.get_height(focus.font_size)+maxf(float(focus.line_spacing),0.0)
					_focus_half_units=Vector2(longest+2.0*focus.outline_size,line_height*lines.size()+2.0*focus.outline_size)*0.5
				var limit:=minf(FOCUS_MAX_PROJECTED_WIDTH,screen.size.x*0.153)
				pixels=minf(FOCUS_WORLD_PIXEL,limit/maxf(1.0,2.0*_focus_half_units.x*per_unit))
				var half:=_focus_half_units*per_unit*pixels
				var aim_delta:=(center-screen.get_center()).abs()
				var distance:=(aim_delta-half-Vector2(36,28)).max(Vector2.ZERO).length()
				var near:=1.0-smoothstep(4.0,8.0,cam.global_position.distance_to(point))
				opacity=lerpf(1.0,smoothstep(2.0,36.0,distance),near)
	focus.pixel_size=pixels
	focus.visible=opacity>0.02
	if focus.visible:
		focus.modulate.a=opacity*_focus_alpha
		focus.outline_modulate.a=opacity*_focus_outline_alpha

func pointer_block(e:InputEvent)->bool:
	return near_button.visible and (e is InputEventScreenTouch or e is InputEventMouseButton) and near_button.get_global_rect().has_point(e.position)

func interact()->void:
	if claimed or game.player.position.distance_to(position)>=2.05:
		return
	if opened:
		claimed=true
		loot.queue_free()
		game.chest_rewards[reward]=rarity
		if reward=="rifle":
			game.rifle_ammo=game.rifle_capacity()
		game.equip(reward=="rifle")
		game.save_checkpoint(true)
		focus.text="CHECKPOINT"
		near_button.hide()
		game.announce(rarity.to_upper()+" "+reward.to_upper()+" EQUIPPED")
		game.refresh()
		return
	opened=true
	near_button.text="TAKE "+reward.to_upper()
	focus.text=rarity.to_upper()+" "+reward.to_upper()+"\n"+("DMG +2 • FIRE RATE ++" if rarity=="Ultra" else "DMG +1 • FIRE RATE +" if rarity=="Rare" else "FIRE RATE +" if rarity=="Uncommon" else "STANDARD")
	focus.position.z=0.70
	focus.position.y=1.82
	create_tween().tween_property(lid,"rotation:x",-1.17,0.28)
	loot=Node3D.new()
	add_child(loot)
	loot.position=Vector3(0,0.7,0.67)
	var mesh:Node3D=game.make_weapon(loot,Vector3.ZERO,reward=="rifle")
	mesh.scale=Vector3.ONE*1.45
	var border:=StandardMaterial3D.new()
	border.cull_mode=BaseMaterial3D.CULL_FRONT
	border.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	border.albedo_color=TINTS[rarity]
	for node in mesh.get_children():
		if node is MeshInstance3D:
			var outline:=MeshInstance3D.new()
			outline.mesh=node.mesh
			outline.material_override=border
			outline.position=node.position
			outline.scale=Vector3.ONE*1.16
			mesh.add_child(outline)
	var l:=OmniLight3D.new()
	l.omni_range=2.7
	l.light_color=TINTS[rarity]
	l.light_energy=1.25
	loot.add_child(l)
