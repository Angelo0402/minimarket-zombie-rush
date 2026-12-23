extends Control
## Opt-in arcade status overlay. All game state comes from the attached game.
const HUD_PATH="res://night_district_hud.gd"
const INK:=Color("#f7faf4")
const TEXT_DIM:=Color("#a8b7b4")
const SHADOW:=Color("#0c141adb")
const PLATE:=Color("#111a20ae")
const MONEY_COLOR:=Color("#f3d263")
const HP_FILL:=Color("#ff555e")
const HP_TRACK:=Color("#45252f")
const HP_DAMAGE_TIME:=0.28
# The runtime reset/heal cap is 100; no separate armor is exposed here.
const NIGHT_MAX_HP:=100
const XP_COLOR:=Color("#f3c875")
const POWER_COLOR:=Color("#a5ffee")
const COMBO_COLOR:=Color("#ff6968")
const ARC_COLOR:=Color("#97e6ff")
const UI_BORDER:=Color("#71817f58")
const NEXT_DIM:=Color("#adbab998")
const GUN_POLYGONS:Dictionary={
	"pistol":[Vector2(0,0),Vector2(30,0),Vector2(30,6),Vector2(17,6),Vector2(17,9),Vector2(13,9),Vector2(10,15),Vector2(3,15),Vector2(5,6),Vector2(0,6)],
	"rifle":[Vector2(0,3),Vector2(8,6),Vector2(16,2),Vector2(31,2),Vector2(31,4),Vector2(44,4),Vector2(44,7),Vector2(31,7),Vector2(31,10),Vector2(24,10),Vector2(23,15),Vector2(18,15),Vector2(18,10),Vector2(14,10),Vector2(11,12),Vector2(8,10),Vector2(0,10)],
	"long":[Vector2(0,4),Vector2(9,6),Vector2(16,2),Vector2(27,2),Vector2(27,4),Vector2(48,4),Vector2(48,8),Vector2(31,8),Vector2(31,10),Vector2(24,10),Vector2(24,14),Vector2(20,14),Vector2(19,10),Vector2(16,10),Vector2(14,13),Vector2(9,10),Vector2(0,11)],
}
var game:Node3D
var arc_button:Button
var hd_panel:StyleBoxFlat
var hd_arc_panel:StyleBoxFlat
var appearance:Array=[]
var score:int
var streak:int
var streak_band:int
var arc_charge:int
var arc_limit:int
var hp:int
var _hp_seen:=false
var _damage_start:int
var _damage_left:=0.0
var speed_left_seconds:int
var speed_fraction:int
var rapid_active:bool
var xp_status:Dictionary={}
var cash:int
var ammo_count:int
var live_count:int
var wave_number:int
var weapon:String
var other_arms:Array[String]=[]
var grenade_count:int
var dash_fraction:int
var hidden_by_mode:bool
var action_buttons:Dictionary={}
var crouched:=false
var melee_cd:=0.0
var reload_left:=0.0
var aim_held:=false

var layout_only:=false
var open_wave_countdown:=0
var open_pickup_notice:=false
var open_ammo_warning:=""

static func attach(g:Node3D,presentation_only:bool=false)->Control:
	var layer:Control=load(HUD_PATH).new()
	g.ui.add_child(layer)
	layer.configure(g,presentation_only)
	return layer

func configure(g:Node3D,presentation_only:bool=false)->void:
	layout_only=presentation_only
	hd_panel=_panel_style(PLATE)
	hd_arc_panel=_panel_style(Color("#13252dd9"))
	game=g
	name="NightDistrictHUD"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(g.mobile_combat_hud):
		g.mobile_combat_hud.hide()
	if is_instance_valid(g.speed_label):
		g.speed_label.modulate.a=0.0
	if is_instance_valid(g.hint):
		g.hint.hide()
	if is_instance_valid(g.banner):
		g.banner.offset_top=132.0
	# Touch/game plumbing remains on the existing controls. Override only visual appearance.
	for control in [g.throw_button,g.switch_button,g.player_dash.button]:
		if is_instance_valid(control):
			control.modulate.a=0.0
	if layout_only and is_instance_valid(g.switch_button):
		# Fixed above FIRE. The hit control and our drawn plate use identical bounds.
		g.switch_button.offset_left=-202
		g.switch_button.offset_right=-42
		g.switch_button.offset_top=-297
		g.switch_button.offset_bottom=-224
	if not layout_only:
		arc_button=Button.new()
		arc_button.name="ArcDischarge"
		arc_button.focus_mode=Control.FOCUS_NONE
		arc_button.modulate.a=0.0
		arc_button.tooltip_text="Arc Discharge"
		add_child(arc_button)
		arc_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		arc_button.offset_left=-365
		arc_button.offset_right=-228
		arc_button.offset_top=-106
		arc_button.offset_bottom=-39
		arc_button.pressed.connect(_arc_press)
	for spec in [["aim",-235,-350],["jump",-122,-362],["crouch",-325,-335],["reload",-410,-300],["melee",-485,-250]]:
		var b:=Button.new()
		b.name="Hud_"+String(spec[0])
		b.focus_mode=Control.FOCUS_NONE
		b.modulate.a=0.0
		b.tooltip_text=String(spec[0]).to_upper()
		add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		b.offset_left=int(spec[1])-32; b.offset_right=int(spec[1])+32
		b.offset_top=int(spec[2])-32; b.offset_bottom=int(spec[2])+32
		action_buttons[spec[0]]=b
		b.pressed.connect(_action_press.bind(String(spec[0])))
		b.button_down.connect(func(): if spec[0]=="aim": aim_held=true)
		b.button_up.connect(func(): if spec[0]=="aim": aim_held=false)
	resized.connect(queue_redraw)
	set_process(true)
	_process(0.0)

func _arc_press()->void:
	if is_instance_valid(game) and game.has_method("use_night_arc") and not get_tree().paused:
		game.call("use_night_arc")

func _action_press(kind:String)->void:
	if not is_instance_valid(game) or get_tree().paused or game.health<=0 or hidden_by_mode:
		return
	match kind:
		"jump":
			if absf(game.player.position.y)<0.02:
				var tw:=create_tween()
				tw.tween_property(game.player,"position:y",0.55,0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(game.player,"position:y",0.0,0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"crouch":
			crouched=not crouched
			game.player.scale.y=0.78 if crouched else 1.0
		"reload":
			if game.special_weapon.is_empty() and not game.using_rifle and game.pistol_ammo<game.PISTOL_CAPACITY and reload_left<=0.0:
				reload_left=0.9
				game.fire_cd=maxf(game.fire_cd,0.9)
				if game.player.has_meta(&"organic_hero_active") or game.player.has_meta("angelo_character"):
					game.player.set_meta(&"hero_reload_pose_left",0.9)
				game.pistol_ammo=game.PISTOL_CAPACITY
				game.sync_weapon(); game.refresh()
		"melee":
			if melee_cd>0.0: return
			melee_cd=0.55
			var fwd:=Basis(Vector3.UP,game.yaw)*Vector3.FORWARD
			var best:Node3D=null; var best_d:=1.7
			for actor in game.wave_actors:
				if not is_instance_valid(actor): continue
				var delta:Vector3=actor.position-game.player.position; delta.y=0.0
				var d:=delta.length()
				if d<best_d and (d<0.4 or delta.normalized().dot(fwd)>0.35):
					best=actor; best_d=d
			if best!=null:
				game.hit_wave_enemy(best,best.position+Vector3.UP*1.0,2,fwd,"melee")
	queue_redraw()

func pointer_blocks(at:Vector2)->bool:
	if is_instance_valid(arc_button) and arc_button.is_visible_in_tree() and arc_button.get_global_rect().has_point(at):
		return true
	for b in action_buttons.values():
		if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(at):
			return true
	return false

func _process(dt:float)->void:
	if not is_instance_valid(game):
		return
	var mode:Variant=game.get("night_combat")
	# Paint only on change; camera movement and the rest of the render loop add no HUD allocations.
	score=int(mode.score) if is_instance_valid(mode) else 0
	streak=int(mode.combo) if is_instance_valid(mode) else 0
	streak_band=clampi(ceili(float(mode.combo_left)*5.0),0,17) if is_instance_valid(mode) else 0
	arc_charge=int(mode.charge) if is_instance_valid(mode) else 0
	arc_limit=int(mode.max_charge) if is_instance_valid(mode) else 0
	var previous_tail:=_damage_left
	melee_cd=maxf(0.0,melee_cd-dt); reload_left=maxf(0.0,reload_left-dt)
	if aim_held: game.fire_focus_left=0.2
	_damage_left=maxf(0.0,_damage_left-dt)
	var live_hp:int=game.health
	if _hp_seen and live_hp<hp and not hidden_by_mode and not game.changing_map and not game.intro_playing:
		_damage_start=hp
		_damage_left=HP_DAMAGE_TIME
	elif live_hp>hp or game.changing_map or game.intro_playing:
		_damage_left=0.0
	hp=live_hp
	_hp_seen=true
	speed_left_seconds=ceili(game.speed_boost_left)
	speed_fraction=clampi(ceili(game.speed_boost_left*24.0/game.SPEED_BOOST_SECONDS),0,24)
	rapid_active=game.upgrades.has("rapid")
	xp_status=game.call("weapon_xp_status") if game.has_method("weapon_xp_status") else {}
	cash=game.money
	ammo_count=game.ammo
	live_count=game.wave_actors.size()+game.wave_queue.size()
	wave_number=game.wave
	grenade_count=game.grenades
	dash_fraction=clampi(roundi(game.player_dash.gauge.value*12),0,12)
	weapon=game.special_weapon if not game.special_weapon.is_empty() else "rifle" if game.using_rifle else "pistol"
	var next_arms:Array[String]=[]
	if weapon!="pistol":
		next_arms.append("pistol")
	if weapon!="rifle" and (game.rifle_ammo>0 or (layout_only and game.weapon_collected)):
		next_arms.append("rifle")
	for key:Variant in game.special_ammo:
		if String(key)!=weapon and (layout_only or int(game.special_ammo[key])>0) and next_arms.size()<3:
			next_arms.append(String(key))
	other_arms=next_arms
	hidden_by_mode=game.changing_map or game.intro_playing
	if is_instance_valid(arc_button):
		arc_button.visible=not hidden_by_mode
		arc_button.disabled=arc_charge<=0 or hp<=0
	if layout_only and is_instance_valid(game.mobile_combat_hud):
		var original:Control=game.mobile_combat_hud
		var notices:bool=original.show_polish()
		open_wave_countdown=original.next_wave_seconds if notices else 0
		open_pickup_notice=notices and original.rifle_pickup_notice
		open_ammo_warning=original.ammo_warning()
		if notices and ammo_count==0 and weapon!="pistol":
			open_ammo_warning="EMPTY  •  SWITCH"
		elif weapon=="flame" and open_ammo_warning=="LOW AMMO":
			open_ammo_warning="LOW FUEL"
	var snapshot:Array=[score,streak,streak_band,arc_charge,arc_limit,hp,cash,ammo_count,live_count,wave_number,grenade_count,dash_fraction,speed_left_seconds,speed_fraction,rapid_active,xp_status,weapon,other_arms,hidden_by_mode,game.switch_button.visible,open_wave_countdown,open_pickup_notice,open_ammo_warning,crouched,melee_cd>0.0,reload_left>0.0,aim_held,game.player.position]
	if snapshot!=appearance or previous_tail!=_damage_left:
		appearance=snapshot
		queue_redraw()

func digits(value:int)->String:
	var numeral:=str(value)
	var result:=""
	for i in numeral.length():
		if i>0 and (numeral.length()-i)%3==0:
			result+=" "
		result+=numeral[i]
	return result

func word(value:String,x:float,y:float,pt:int,tint:Color=INK,align:float=0.0)->void:
	var font:Font=get_theme_default_font()
	var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	var point:=Vector2(x-width*align,y)
	draw_string_outline(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,5,SHADOW)
	draw_string(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,tint)

func _panel_style(fill:Color)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=Color("#9fd8e883")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.shadow_color=Color(0,0,0,0.30)
	style.shadow_size=3
	style.shadow_offset=Vector2(0,2)
	return style

func rect_border(r:Rect2,fill:Color=PLATE)->void:
	var style:StyleBoxFlat=hd_panel if fill==PLATE else hd_arc_panel if fill==Color("#13252dd9") else null
	if style!=null:
		draw_style_box(style,r)
		draw_line(r.position+Vector2(8,3),r.position+Vector2(r.size.x-8,3),Color("#ffffff30"),1.0)
	else:
		draw_rect(r,fill)
		draw_line(r.position,r.position+Vector2(r.size.x,0),UI_BORDER,2.0)
		draw_line(r.end-Vector2(r.size.x,0),r.end,Color("#81a1a03c"),1.0)

func poly(at:Vector2,points:Array,tint:Color,factor:float=1.0)->void:
	var result:=PackedVector2Array()
	for p:Vector2 in points:
		result.append(at+p*factor)
	draw_colored_polygon(result,tint)

func gun(at:Vector2,key:String,scale_value:float=1.0,tint:Color=INK)->void:
	var family:="pistol" if key=="pistol" else "long" if key=="sniper" or key=="heavy_rifle" else "rifle"
	poly(at+Vector2(2,3),GUN_POLYGONS[family],SHADOW,scale_value)
	poly(at,GUN_POLYGONS[family],tint,scale_value)

func health_bar(at:Vector2)->void:
	var bounds:=Rect2(at,Vector2(168,23))
	draw_rect(Rect2(bounds.position+Vector2(1,3),bounds.size),SHADOW)
	draw_rect(bounds,HP_TRACK)
	var amount:=clampf(float(hp)/NIGHT_MAX_HP,0.0,1.0)*bounds.size.x
	if amount>0.0:
		draw_rect(Rect2(bounds.position,Vector2(amount,bounds.size.y)),HP_FILL)
	if _damage_left>0.0:
		var old_width:=clampf(float(_damage_start)/NIGHT_MAX_HP,0.0,1.0)*bounds.size.x
		var accent:=_damage_left/HP_DAMAGE_TIME
		if old_width>amount:
			draw_rect(Rect2(bounds.position+Vector2(amount,0),Vector2((old_width-amount)*accent,bounds.size.y)),Color(1.0,0.78,0.65,accent*0.8))
	draw_rect(bounds,UI_BORDER,false,1.0)

func coin(at:Vector2)->void:
	var points:=[Vector2(5,0),Vector2(15,0),Vector2(20,5),Vector2(20,15),Vector2(15,20),Vector2(5,20),Vector2(0,15),Vector2(0,5)]
	poly(at+Vector2(1,2),points,SHADOW)
	poly(at,points,MONEY_COLOR)
	draw_rect(Rect2(at+Vector2(8,4),Vector2(4,12)),Color("#9b692b"))

func bolt(at:Vector2,tint:Color,factor:float=1.0)->void:
	var points:=[Vector2(12,0),Vector2(24,0),Vector2(16,10),Vector2(25,10),Vector2(4,30),Vector2(9,17),Vector2(1,17)]
	poly(at,points,tint,factor)

func gren(at:Vector2,tint:Color)->void:
	draw_rect(Rect2(at+Vector2(6,4),Vector2(11,5)),tint)
	draw_arc(at+Vector2(17,4),4.5,PI,TAU+PI,20,tint,2.0,true)
	poly(at,[Vector2(5,9),Vector2(18,9),Vector2(21,13),Vector2(21,21),Vector2(17,25),Vector2(6,25),Vector2(2,21),Vector2(2,13)],tint)
	draw_line(at+Vector2(6,15),at+Vector2(17,15),SHADOW,2.0)
	draw_line(at+Vector2(6,19),at+Vector2(17,19),SHADOW,2.0)

func action_bounds(button:Control)->Rect2:
	var r:=button.get_global_rect()
	r.position-=get_global_rect().position
	return r

func circle_button(c:Vector2,r:float,label:String,tint:Color=INK,active:bool=false)->void:
	draw_circle(c,r,Color(0.07,0.09,0.11,0.62 if not active else 0.82),true,-1,true)
	draw_arc(c,r,0,TAU,48,Color("#53e6e0") if active else Color(1,1,1,0.82),2.5,true)
	word(label,c.x,c.y+5,13,tint,0.5)

func minimap(c:Vector2,r:float)->void:
	draw_circle(c,r,Color(0.05,0.08,0.10,0.66),true,-1,true)
	draw_arc(c,r,0,TAU,56,Color(1,1,1,0.75),2.0,true)
	draw_arc(c,r*0.62,0,TAU,40,Color(0.35,0.9,0.9,0.28),1.0,true)
	word("N",c.x,c.y-r+15,12,Color("#53e6e0"),0.5)
	if is_instance_valid(game):
		for actor in game.wave_actors:
			if not is_instance_valid(actor): continue
			var rel:=Vector2(actor.position.x-game.player.position.x,actor.position.z-game.player.position.z)
			var pt:=c+rel.clamp(Vector2(-18,-18),Vector2(18,18))/18.0*(r-8.0)
			draw_circle(pt,3.5,Color("#ff555e"),true,-1,true)
	draw_circle(c,4.5,Color("#53e6e0"),true,-1,true)
	var fwd:=Vector2(-sin(game.yaw),-cos(game.yaw)) if is_instance_valid(game) else Vector2.UP
	draw_line(c,c+fwd*13.0,Color("#53e6e0"),2.5,true)

func _draw()->void:
	if not is_instance_valid(game) or hidden_by_mode:
		return
	var safe:=32.0
	if DisplayServer.get_name()!="headless" and OS.has_feature("mobile"):
		var screen_safe:Rect2i=DisplayServer.get_display_safe_area()
		if screen_safe.has_area() and DisplayServer.window_get_size().x>0:
			safe=maxf(safe,float(screen_safe.position.x)*size.x/float(DisplayServer.window_get_size().x)+18.0)
	var left:=safe
	var top:=29.0
	coin(Vector2(left,top+1))
	word(digits(cash),left+31,top+22,32,MONEY_COLOR)
	health_bar(Vector2(left,top+43))
	if hp>0 and hp<=25:
		var low_hp:=Rect2(left+180,top+39,105,30)
		draw_rect(low_hp,Color("#20151fee"))
		draw_rect(low_hp,Color("#ffbc65"),false,2.0)
		word("LOW · %d HP"%hp,low_hp.get_center().x,top+60,16,Color("#ffe5b1"),0.5)
	else:
		word("%d HP"%hp,left+184,top+61,19,INK)
	var power_y:=top+142
	# Follow the existing START button, never modify its layout or input hitbox.
	if is_instance_valid(game.pause_panel) and is_instance_valid(game.pause_panel.start_button):
		power_y=maxf(power_y,action_bounds(game.pause_panel.start_button).end.y+10.0)
	if speed_left_seconds>0:
		var chip:=Rect2(left,power_y,163,35)
		rect_border(chip,Color("#0f312fc9"))
		bolt(chip.position+Vector2(8,7),POWER_COLOR,0.54)
		word("SPEED  %d s"%speed_left_seconds,chip.position.x+31,chip.position.y+22,16,POWER_COLOR)
		draw_rect(Rect2(chip.position+Vector2(8,29),Vector2(147,3)),Color("#294743"))
		draw_rect(Rect2(chip.position+Vector2(8,29),Vector2(147.0*speed_fraction/24.0,3)),POWER_COLOR)
		power_y+=42
	if rapid_active:
		var chip:=Rect2(left,power_y,163,30)
		rect_border(chip,Color("#122630d9"))
		bolt(chip.position+Vector2(8,6),ARC_COLOR,0.55)
		word("RAPID FIRE",chip.position.x+31,chip.position.y+21,15,ARC_COLOR)
	var center:=size.x*0.5
	minimap(Vector2(size.x-72,72),46)
	rect_border(Rect2(center-170,top-8,340,86 if not layout_only else 62))
	if not layout_only:
		var score_text:=digits(score)
		word(score_text,center,top+32,mini(61,floori(550.0/float(maxi(1,score_text.length())))),INK,0.5)
		word("%dx"%streak if streak>0 else "0x",center,top+65,33,COMBO_COLOR if streak>0 else TEXT_DIM,0.5)
		if streak>0:
			var progress:=Rect2(center-37,top+71,74,3)
			draw_rect(progress,SHADOW)
			draw_rect(Rect2(progress.position,Vector2(progress.size.x*streak_band/17.0,progress.size.y)),COMBO_COLOR)
	word("WAVE  %d   /   %02d LEFT"%[wave_number,live_count],center,top+(32 if layout_only else 96),18,TEXT_DIM,0.5)
	if layout_only:
		if open_wave_countdown>0:
			word("NEXT WAVE  %d"%open_wave_countdown,center,top+55,17,MONEY_COLOR,0.5)
		elif open_pickup_notice:
			word("RIFLE PICKED UP",center,top+55,17,POWER_COLOR,0.5)
	# Gear panel lives clear of the default left thumb rest at x122.
	var gear:=Rect2(center-150,size.y-104,300,92)
	rect_border(gear)
	gun(gear.position+Vector2(13,18),weapon,1.25)
	word(str(ammo_count),gear.end.x-12,gear.position.y+41,39,INK if ammo_count>0 else COMBO_COLOR,1.0)
	var gear_caption:=open_ammo_warning if not open_ammo_warning.is_empty() else weapon.replace("_"," ").to_upper()
	word(gear_caption,gear.position.x+13,gear.position.y+59,15,MONEY_COLOR if not open_ammo_warning.is_empty() else TEXT_DIM)
	if not xp_status.is_empty():
		var level:=int(xp_status.get("level",1))
		var earned:=int(xp_status.get("xp",0))
		var goal:=int(xp_status.get("needed",xp_status.get("goal",0)))
		var at_max:=bool(xp_status.get("maxed",goal<=0))
		var fraction:=1.0 if at_max else clampf(float(earned)/float(maxi(goal,1)),0.0,1.0)
		word("LVL %d"%level,gear.position.x+13,gear.position.y+80,15,XP_COLOR)
		word("MAX LVL" if at_max else "%d / %d XP"%[earned,goal],gear.end.x-12,gear.position.y+80,14,XP_COLOR,1.0)
		var xp_track:=Rect2(gear.position+Vector2(13,88),Vector2(180,6))
		draw_rect(xp_track,Color("#453c2d"))
		draw_rect(Rect2(xp_track.position,Vector2(xp_track.size.x*fraction,xp_track.size.y)),XP_COLOR)
	health_bar(Vector2(gear.position.x+118,gear.position.y+62))
	var slot:=Vector2(gear.position.x+14,gear.position.y+(99.0 if not xp_status.is_empty() else 75.0))
	for key:String in other_arms:
		gun(slot,key,0.63,NEXT_DIM)
		slot.x+=42.0
	if is_instance_valid(game.throw_button):
		var r:=action_bounds(game.throw_button)
		var p:=r.get_center()
		var tint:=INK if grenade_count>0 else TEXT_DIM
		circle_button(p,36,"",tint,grenade_count>0)
		gren(p-Vector2(18,16),tint)
		word(str(grenade_count),p.x+16,p.y+22,20,tint,0.5)
	if game.switch_button.visible:
		var bounds:=action_bounds(game.switch_button)
		var p:=bounds.get_center()
		circle_button(p,42,"",INK,true)
		if layout_only:
			word("SWITCH",p.x,p.y+30,13,INK,0.5)
			p.y-=10
		draw_line(p+Vector2(-13,-4),p+Vector2(11,-4),INK,3,true)
		draw_line(p+Vector2(13,5),p+Vector2(-11,5),INK,3,true)
		poly(p,[Vector2(8,-10),Vector2(15,-4),Vector2(8,1)],INK)
		poly(p,[Vector2(-8,0),Vector2(-15,5),Vector2(-8,11)],INK)
	var dash:=action_bounds(game.player_dash.button).get_center()
	circle_button(dash,36,"",INK,dash_fraction==12)
	var dash_tint:=INK if dash_fraction==12 else TEXT_DIM
	poly(dash,[Vector2(-17,-7),Vector2(-11,-7),Vector2(-4,0),Vector2(-11,7),Vector2(-17,7),Vector2(-10,0)],dash_tint)
	poly(dash,[Vector2(-5,-7),Vector2(1,-7),Vector2(8,0),Vector2(1,7),Vector2(-5,7),Vector2(2,0)],dash_tint)
	draw_rect(Rect2(dash+Vector2(-22,12),Vector2(44,3)),SHADOW)
	if dash_fraction>0:
		draw_rect(Rect2(dash+Vector2(-22,12),Vector2(44*dash_fraction/12.0,3)),dash_tint)
	var labels:={"aim":"AIM","jump":"JUMP","crouch":"CROUCH","reload":"RELOAD","melee":"MELEE"}
	for kind in action_buttons:
		var b:Control=action_buttons[kind]
		var active:bool=(kind=="aim" and aim_held) or (kind=="crouch" and crouched) or (kind=="reload" and reload_left>0.0) or (kind=="melee" and melee_cd>0.0)
		circle_button(action_bounds(b).get_center(),32,labels[kind],INK,active)
	if not is_instance_valid(arc_button):
		return
	var arc:=action_bounds(arc_button).get_center()
	circle_button(arc,40,"",INK,arc_charge>0)
	var arc_tint:=ARC_COLOR if arc_charge>0 else TEXT_DIM
	bolt(arc-Vector2(39,15),arc_tint,0.86)
	word("ARC",arc.x-9,arc.y-2,15,arc_tint)
	word("%d/%d"%[arc_charge,arc_limit],arc.x+37,arc.y+16,21,arc_tint,1.0)
