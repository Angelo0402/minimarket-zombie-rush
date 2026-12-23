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
			control.visible=false
			control.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if layout_only and is_instance_valid(g.switch_button):
		# Fixed above FIRE. The hit control and our drawn plate use identical bounds.
		g.switch_button.offset_left=-202
		g.switch_button.offset_right=-42
		g.switch_button.offset_top=-297
		g.switch_button.offset_bottom=-224
	for spec in [["aim",-252,-210],["jump",-122,-285],["crouch",-285,-122],["reload",-235,-52]]:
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
	for control in [game.throw_button,game.switch_button,game.player_dash.button]:
		if is_instance_valid(control) and control.visible:
			control.visible=false
			control.mouse_filter=Control.MOUSE_FILTER_IGNORE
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
	var safe:=28.0
	if DisplayServer.get_name()!="headless" and OS.has_feature("mobile"):
		var screen_safe:Rect2i=DisplayServer.get_display_safe_area()
		if screen_safe.has_area() and DisplayServer.window_get_size().x>0:
			safe=maxf(safe,float(screen_safe.position.x)*size.x/float(DisplayServer.window_get_size().x)+14.0)
	var left:=safe
	var top:=24.0
	# Top-left compact: money + health only.
	coin(Vector2(left,top))
	word("$"+digits(cash),left+28,top+19,24,MONEY_COLOR)
	health_bar(Vector2(left,top+32))
	word("%d"%hp,left+176,top+50,16,COMBO_COLOR if hp<=25 else INK)
	# Top-center compact wave pill. Center of screen stays free.
	var center:=size.x*0.5
	rect_border(Rect2(center-105,top-6,210,40))
	word("WAVE %d  ·  %02d LEFT"%[wave_number,live_count],center,top+21,17,INK,0.5)
	if open_wave_countdown>0:
		word("NEXT %d"%open_wave_countdown,center,top+52,15,MONEY_COLOR,0.5)
	elif open_pickup_notice:
		word("RIFLE",center,top+52,15,POWER_COLOR,0.5)
	# Bottom-center compact ammo only.
	var ammo_text:=str(ammo_count)
	rect_border(Rect2(center-62,size.y-58,124,44))
	gun(Vector2(center-48,size.y-44),weapon,0.9)
	word(ammo_text,center+48,size.y-24,28,INK if ammo_count>0 else COMBO_COLOR,1.0)
	if not open_ammo_warning.is_empty():
		word(open_ammo_warning,center,size.y-66,14,MONEY_COLOR,0.5)
	# Essential touch buttons only: AIM / JUMP / CROUCH / RELOAD around FIRE.
	var labels:={"aim":"AIM","jump":"JUMP","crouch":"CROUCH","reload":"RELOAD"}
	for kind in action_buttons:
		if not labels.has(kind):
			continue
		var b:Control=action_buttons[kind]
		var active:bool=(kind=="aim" and aim_held) or (kind=="crouch" and crouched) or (kind=="reload" and reload_left>0.0)
		circle_button(action_bounds(b).get_center(),30,labels[kind],INK,active)
