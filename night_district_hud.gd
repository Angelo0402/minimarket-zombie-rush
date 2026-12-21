extends Control
## Opt-in arcade status overlay. All game state comes from the attached game.
const HUD_PATH="res://night_district_hud.gd"
const INK:=Color("#f7faf4")
const TEXT_DIM:=Color("#a8b7b4")
const SHADOW:=Color("#0c141adb")
const PLATE:=Color("#111a20ae")
const MONEY_COLOR:=Color("#f3d263")
const HP_FILL:=Color("#ff2e35")
const BUTTON_FILL:=Color(0.03,0.06,0.08,0.26)
const PILL_FILL:=Color(0.03,0.05,0.07,0.50)
const GRENADE_ICON:=preload("res://hud_hd/grenade.png")
const DASH_ICON:=preload("res://hud_hd/dash.png")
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
var reload_button:Button
var pistol_count:int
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

static func attach(g:Node3D)->Control:
	var layer:Control=load(HUD_PATH).new()
	g.ui.add_child(layer)
	layer.configure(g)
	return layer

func configure(g:Node3D)->void:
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
	arc_button=Button.new()
	arc_button.name="ArcDischarge"
	arc_button.focus_mode=Control.FOCUS_NONE
	arc_button.modulate.a=0.0
	arc_button.tooltip_text="Arc Discharge"
	add_child(arc_button)
	arc_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	arc_button.offset_left=-272
	arc_button.offset_right=-212
	arc_button.offset_top=-375
	arc_button.offset_bottom=-315
	arc_button.pressed.connect(_arc_press)
	# Photo cluster: real hitboxes move, input owners/signals stay the game's.
	_place(g.throw_button,-284,-200,-300,-216) # grenade circle c=(-242,-258)
	_place(g.player_dash.button,-327,-251,-135,-59) # dash circle c=(-289,-97)
	# Tap the ammo pill (top-right) to cycle weapon: switch_button is that tap.
	g.switch_button.anchor_left=1.0
	g.switch_button.anchor_right=1.0
	g.switch_button.anchor_top=0.0
	g.switch_button.anchor_bottom=0.0
	g.switch_button.offset_left=-302
	g.switch_button.offset_right=-22
	g.switch_button.offset_top=14
	g.switch_button.offset_bottom=72
	reload_button=Button.new()
	reload_button.name="ReloadPistol"
	reload_button.focus_mode=Control.FOCUS_NONE
	reload_button.modulate.a=0.0
	reload_button.tooltip_text="Reload pistol"
	add_child(reload_button)
	reload_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	reload_button.offset_left=-327
	reload_button.offset_right=-251
	reload_button.offset_top=-214
	reload_button.offset_bottom=-138
	reload_button.pressed.connect(_reload_press)
	_suppress_duplicates()
	resized.connect(queue_redraw)
	set_process(true)
	_process(0.0)

func _suppress_duplicates()->void:
	# Sin duplicados: this HUD owns health/round/ammo/crosshair/cluster art.
	# Legacy controls keep input only; re-assert every frame in case refresh()
	# or another system re-shows them.
	if is_instance_valid(game.mobile_combat_hud):
		game.mobile_combat_hud.hide()
	if is_instance_valid(game.speed_label):
		game.speed_label.modulate.a=0.0
	if is_instance_valid(game.hint):
		game.hint.hide()
	if is_instance_valid(game.reticle):
		game.reticle.hide() # HUD draws the photo crosshair
	if is_instance_valid(game.alarm_label):
		game.alarm_label.hide() # overlapped the status chips; banner owns cues
	for control in [game.throw_button,game.switch_button,game.player_dash.button]:
		if is_instance_valid(control):
			control.modulate.a=0.0

func _place(control:Control,l:float,r:float,t:float,b:float)->void:
	if not is_instance_valid(control):
		return
	control.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	control.offset_left=l
	control.offset_right=r
	control.offset_top=t
	control.offset_bottom=b

func _reload_press()->void:
	# Pistol reserve is infinite (auto-refill at 0); reload tops its magazine.
	if is_instance_valid(game) and not get_tree().paused and game.pistol_ammo<game.PISTOL_CAPACITY:
		game.pistol_ammo=game.PISTOL_CAPACITY
		game.sync_weapon()
		game.refresh()
		queue_redraw()

func _arc_press()->void:
	if is_instance_valid(game) and game.has_method("use_night_arc") and not get_tree().paused:
		game.call("use_night_arc")

func pointer_blocks(at:Vector2)->bool:
	for button in [arc_button,reload_button]:
		if is_instance_valid(button) and button.is_visible_in_tree() and button.get_global_rect().has_point(at):
			return true
	return false

func _process(dt:float)->void:
	if not is_instance_valid(game):
		return
	_suppress_duplicates()
	var mode:Variant=game.get("night_combat")
	# Paint only on change; camera movement and the rest of the render loop add no HUD allocations.
	score=int(mode.score) if is_instance_valid(mode) else 0
	streak=int(mode.combo) if is_instance_valid(mode) else 0
	streak_band=clampi(ceili(float(mode.combo_left)*5.0),0,17) if is_instance_valid(mode) else 0
	arc_charge=int(mode.charge) if is_instance_valid(mode) else 0
	arc_limit=int(mode.max_charge) if is_instance_valid(mode) else 0
	var previous_tail:=_damage_left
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
	pistol_count=game.pistol_ammo
	dash_fraction=clampi(roundi(game.player_dash.gauge.value*12),0,12)
	weapon=game.special_weapon if not game.special_weapon.is_empty() else "rifle" if game.using_rifle else "pistol"
	var next_arms:Array[String]=[]
	if weapon!="pistol":
		next_arms.append("pistol")
	if weapon!="rifle" and game.rifle_ammo>0:
		next_arms.append("rifle")
	for key:Variant in game.special_ammo:
		if String(key)!=weapon and int(game.special_ammo[key])>0 and next_arms.size()<3:
			next_arms.append(String(key))
	other_arms=next_arms
	hidden_by_mode=game.changing_map or game.intro_playing
	arc_button.visible=not hidden_by_mode
	arc_button.disabled=arc_charge<=0 or hp<=0
	reload_button.visible=not hidden_by_mode
	reload_button.disabled=pistol_count>=game.PISTOL_CAPACITY or hp<=0
	var snapshot:Array=[arc_charge,arc_limit,hp,cash,ammo_count,wave_number,grenade_count,dash_fraction,speed_left_seconds,speed_fraction,rapid_active,xp_status,weapon,hidden_by_mode,pistol_count]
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

func pill(r:Rect2)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=PILL_FILL
	style.border_color=Color(1,1,1,0.48)
	style.set_border_width_all(2)
	style.set_corner_radius_all(int(r.size.y*0.5))
	draw_style_box(style,r)

func circle_button(c:Vector2,r:float,tint:Color=INK)->void:
	draw_circle(c,r,BUTTON_FILL,true,-1,true)
	draw_arc(c,r,0,TAU,48,Color(tint,0.62),2.0,true)

func health_bar(bounds:Rect2)->void:
	pill(bounds)
	# White medical cross, photo style.
	var c:=bounds.position+Vector2(26,bounds.size.y*0.5)
	draw_rect(Rect2(c-Vector2(4,11),Vector2(8,22)),INK)
	draw_rect(Rect2(c-Vector2(11,4),Vector2(22,8)),INK)
	var track:=Rect2(bounds.position+Vector2(52,9),Vector2(bounds.size.x-66,bounds.size.y-18))
	draw_rect(track,HP_TRACK)
	var amount:=clampf(float(hp)/NIGHT_MAX_HP,0.0,1.0)*track.size.x
	if amount>0.0:
		draw_rect(Rect2(track.position,Vector2(amount,track.size.y)),HP_FILL)
		draw_rect(Rect2(track.position,Vector2(amount,5)),Color("#ff8b90"))
	if _damage_left>0.0:
		var old_width:=clampf(float(_damage_start)/NIGHT_MAX_HP,0.0,1.0)*track.size.x
		var accent:=_damage_left/HP_DAMAGE_TIME
		if old_width>amount:
			draw_rect(Rect2(track.position+Vector2(amount,0),Vector2((old_width-amount)*accent,track.size.y)),Color(1.0,0.78,0.65,accent*0.8))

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

func _draw()->void:
	if not is_instance_valid(game) or hidden_by_mode:
		return
	var safe:=24.0
	if DisplayServer.get_name()!="headless" and OS.has_feature("mobile"):
		var screen_safe:Rect2i=DisplayServer.get_display_safe_area()
		if screen_safe.has_area() and DisplayServer.window_get_size().x>0:
			safe=maxf(safe,float(screen_safe.position.x)*size.x/float(DisplayServer.window_get_size().x)+14.0)
	# Top-left: red health pill + coins under it (photo).
	health_bar(Rect2(safe,16,430,46))
	coin(Vector2(safe+4,72))
	word(digits(cash),safe+34,92,27,INK)
	if hp>0 and hp<=25:
		word("LOW HP",safe+150,92,20,Color("#ff8b90"))
	# Active-only status chips, clear of START (ends y160).
	var power_y:=170.0
	if speed_left_seconds>0:
		var chip:=Rect2(safe,power_y,163,35)
		rect_border(chip,Color("#0f312fc9"))
		bolt(chip.position+Vector2(8,7),POWER_COLOR,0.54)
		word("SPEED  %d s"%speed_left_seconds,chip.position.x+31,chip.position.y+22,16,POWER_COLOR)
		draw_rect(Rect2(chip.position+Vector2(8,29),Vector2(147.0*speed_fraction/24.0,3)),POWER_COLOR)
		power_y+=42
	if rapid_active:
		var chip:=Rect2(safe,power_y,163,30)
		rect_border(chip,Color("#122630d9"))
		bolt(chip.position+Vector2(8,6),ARC_COLOR,0.55)
		word("RAPID FIRE",chip.position.x+31,chip.position.y+21,15,ARC_COLOR)
	# Top-center: ROUND pill (real wave).
	var center:=size.x*0.5
	var round_pill:=Rect2(center-115,16,230,48)
	pill(round_pill)
	word("ROUND  %d"%wave_number,center,49,30,INK,0.5)
	# Top-right: gun + ammo pill; tap cycles weapon (switch_button hitbox).
	var ammo_pill:=Rect2(size.x-302,14,280,58)
	pill(ammo_pill)
	gun(ammo_pill.position+Vector2(28,17),weapon,1.55)
	var ammo_text:="%d / ∞"%ammo_count if weapon=="pistol" else str(ammo_count)
	word(ammo_text,ammo_pill.end.x-26,54,34,INK if ammo_count>0 else COMBO_COLOR,1.0)
	if not xp_status.is_empty():
		var goal:=int(xp_status.get("needed",xp_status.get("goal",0)))
		var fraction:=1.0 if bool(xp_status.get("maxed",goal<=0)) else clampf(float(int(xp_status.get("xp",0)))/float(maxi(goal,1)),0.0,1.0)
		var xp_track:=Rect2(ammo_pill.position+Vector2(18,64),Vector2(ammo_pill.size.x-36,4))
		draw_rect(xp_track,Color(1,1,1,0.18))
		draw_rect(Rect2(xp_track.position,Vector2(xp_track.size.x*fraction,4)),XP_COLOR)
		word("LVL %d"%int(xp_status.get("level",1)),ammo_pill.end.x-18,92,15,XP_COLOR,1.0)
	# Center crosshair, photo style.
	var mid:=size*0.5
	for d:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		draw_line(mid+d*7.0+Vector2(1,1),mid+d*17.0+Vector2(1,1),SHADOW,3.0,true)
		draw_line(mid+d*7.0,mid+d*17.0,Color(1,1,1,0.92),2.5,true)
	# Right cluster: arc (small, real charge) / grenade / reload / dash.
	# Fire + joystick art stays with photo_touch_hud in main.
	var arc:=action_bounds(arc_button).get_center()
	circle_button(arc,30,ARC_COLOR if arc_charge>0 else TEXT_DIM)
	bolt(arc-Vector2(10,13),ARC_COLOR if arc_charge>0 else TEXT_DIM,0.72)
	word(str(arc_charge),arc.x+19,arc.y+20,17,ARC_COLOR if arc_charge>0 else TEXT_DIM,0.5)
	if is_instance_valid(game.throw_button):
		var p:=action_bounds(game.throw_button).get_center()
		circle_button(p,42)
		var tint:=INK if grenade_count>0 else TEXT_DIM
		draw_texture_rect(GRENADE_ICON,Rect2(p-Vector2(17,21),Vector2(34,42)),false,Color(1,1,1,0.88 if grenade_count>0 else 0.35))
		word(str(grenade_count),p.x+24,p.y+30,22,tint,0.5)
	var rp:=action_bounds(reload_button).get_center()
	var reload_ready:bool=pistol_count<int(game.PISTOL_CAPACITY)
	circle_button(rp,38,INK if reload_ready else TEXT_DIM)
	var rt:=INK if reload_ready else TEXT_DIM
	draw_arc(rp,17,-2.4,1.9,28,rt,4.0,true)
	poly(rp,[Vector2(10,-22),Vector2(21,-12),Vector2(6,-10)],rt)
	var dash:=action_bounds(game.player_dash.button).get_center()
	circle_button(dash,38)
	if dash_fraction<12:
		draw_arc(dash,38,-PI*0.5,-PI*0.5+TAU*dash_fraction/12.0,32,ARC_COLOR,3.5,true)
	draw_texture_rect(DASH_ICON,Rect2(dash-Vector2(24,19),Vector2(48,38)),false,Color(1,1,1,0.88 if dash_fraction==12 else 0.40))
