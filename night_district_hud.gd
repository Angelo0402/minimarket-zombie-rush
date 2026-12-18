extends Control
## Opt-in arcade status overlay. All game state comes from the attached game.
const HUD_PATH="res://night_district_hud.gd"
const INK:=Color("#f7faf4")
const TEXT_DIM:=Color("#a8b7b4")
const SHADOW:=Color("#0c141adb")
const PLATE:=Color("#111a20ae")
const MONEY_COLOR:=Color("#f3d263")
const HEALTH_COLOR:=Color("#70d688")
const HEALTH_SHADE:=Color("#408c5b")
# Low health must not read as a tiny green sliver: red fill + border + LOW
# label + tinted number (redundant signals, not color alone). PRUEBA.
const LOW_HEALTH_THRESHOLD:=25
const LOW_HEALTH_COLOR:=Color("#ff4b4b")
const LOW_HEALTH_SHADE:=Color("#a21b38")
const CRITICAL_TEXT:=Color("#ffa5a0")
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
var appearance:Array=[]
var score:int
var streak:int
var streak_band:int
var arc_charge:int
var arc_limit:int
var hp:int
var cash:int
var ammo_count:int
var live_count:int
var wave_number:int
var weapon:String
var other_arms:Array[String]=[]
var grenade_count:int
var dash_fraction:int
var hidden_by_mode:bool
# HUD HD (PRUEBA): glossy arcade icons, code-drawn fallback if missing.
var icons:Dictionary={}
var panel_style:StyleBoxFlat
func _load_icons()->void:
	for n in ["heart","coin","bullet","grenade","dash","swap","bolt","flame"]:
		var path:String="res://hud_hd/"+String(n)+".png"
		if ResourceLoader.exists(path):
			icons[n]=load(path)
	panel_style=StyleBoxFlat.new()
	panel_style.bg_color=Color("#101c26d9")
	panel_style.border_color=Color("#9fd8e8aa")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.shadow_color=Color(0,0,0,0.45)
	panel_style.shadow_size=6
	panel_style.shadow_offset=Vector2(0,3)
func draw_icon(n:String,rect:Rect2,tint:Color=Color.WHITE)->bool:
	if not icons.has(n):
		return false
	var tex:Texture2D=icons[n]
	var ts:=tex.get_size()
	var k:=minf(rect.size.x/ts.x,rect.size.y/ts.y)
	var sz:=ts*k
	draw_texture_rect(tex,Rect2(rect.position+(rect.size-sz)*0.5,sz),false,tint)
	return true

static func attach(g:Node3D)->Control:
	var layer:Control=load(HUD_PATH).new()
	g.ui.add_child(layer)
	layer.configure(g)
	return layer

func configure(g:Node3D)->void:
	_load_icons()
	game=g
	name="NightDistrictHUD"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(g.mobile_combat_hud):
		g.mobile_combat_hud.hide()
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
	arc_button.offset_left=-365
	arc_button.offset_right=-228
	arc_button.offset_top=-106
	arc_button.offset_bottom=-39
	arc_button.pressed.connect(_arc_press)
	resized.connect(queue_redraw)
	set_process(true)
	_process(0.0)

func _arc_press()->void:
	if is_instance_valid(game) and game.has_method("use_night_arc") and not get_tree().paused:
		game.call("use_night_arc")

func pointer_blocks(at:Vector2)->bool:
	return is_instance_valid(arc_button) and arc_button.is_visible_in_tree() and arc_button.get_global_rect().has_point(at)

func _process(_dt:float)->void:
	if not is_instance_valid(game):
		return
	var mode:Variant=game.get("night_combat")
	# Paint only on change; camera movement and the rest of the render loop add no HUD allocations.
	score=int(mode.score) if is_instance_valid(mode) else 0
	streak=int(mode.combo) if is_instance_valid(mode) else 0
	streak_band=clampi(ceili(float(mode.combo_left)*5.0),0,17) if is_instance_valid(mode) else 0
	arc_charge=int(mode.charge) if is_instance_valid(mode) else 0
	arc_limit=int(mode.max_charge) if is_instance_valid(mode) else 0
	hp=game.health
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
	if weapon!="rifle" and game.rifle_ammo>0:
		next_arms.append("rifle")
	for key:Variant in game.special_ammo:
		if String(key)!=weapon and int(game.special_ammo[key])>0 and next_arms.size()<3:
			next_arms.append(String(key))
	other_arms=next_arms
	hidden_by_mode=game.changing_map or game.intro_playing
	arc_button.visible=not hidden_by_mode
	arc_button.disabled=arc_charge<=0 or hp<=0
	var snapshot:Array=[score,streak,streak_band,arc_charge,arc_limit,hp,cash,ammo_count,live_count,wave_number,grenade_count,dash_fraction,weapon,other_arms,hidden_by_mode,game.switch_button.visible]
	if snapshot!=appearance:
		appearance=snapshot
		queue_redraw()

func is_low_health(value:int)->bool:
	return value>0 and value<=LOW_HEALTH_THRESHOLD

func health_fill_color(value:int)->Color:
	return LOW_HEALTH_COLOR if is_low_health(value) else HEALTH_COLOR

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

func rect_border(r:Rect2,fill:Color=PLATE)->void:
	if panel_style:
		var st:=panel_style.duplicate() as StyleBoxFlat
		st.bg_color=fill
		draw_style_box(st,r)
		draw_line(r.position+Vector2(12,3),r.position+Vector2(r.size.x-12,3),Color(1,1,1,0.28),2.0)
	else:
		draw_rect(r,fill)

func poly(at:Vector2,points:Array,tint:Color,factor:float=1.0)->void:
	var result:=PackedVector2Array()
	for p:Vector2 in points:
		result.append(at+p*factor)
	draw_colored_polygon(result,tint)

func gun(at:Vector2,key:String,scale_value:float=1.0,tint:Color=INK)->void:
	var family:="pistol" if key=="pistol" else "long" if key=="sniper" or key=="heavy_rifle" else "rifle"
	poly(at+Vector2(2,3),GUN_POLYGONS[family],SHADOW,scale_value)
	poly(at,GUN_POLYGONS[family],tint,scale_value)

func heart(at:Vector2)->void:
	var points:=[Vector2(0,3),Vector2(4,0),Vector2(10,0),Vector2(14,4),Vector2(18,0),Vector2(24,0),Vector2(28,4),Vector2(28,11),Vector2(14,24),Vector2(0,11)]
	poly(at+Vector2(1,3),points,SHADOW)
	poly(at,points,HEALTH_COLOR)
	draw_line(at+Vector2(3,6),at+Vector2(8,3),Color("#c4f6d2"),2)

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
	var safe:=32.0
	if DisplayServer.get_name()!="headless" and OS.has_feature("mobile"):
		var screen_safe:Rect2i=DisplayServer.get_display_safe_area()
		if screen_safe.has_area() and DisplayServer.window_get_size().x>0:
			safe=maxf(safe,float(screen_safe.position.x)*size.x/float(DisplayServer.window_get_size().x)+18.0)
	var left:=safe
	var top:=29.0
	if not draw_icon("coin",Rect2(left-4,top-6,36,36)):
		coin(Vector2(left,top+1))
	word(digits(cash),left+38,top+24,34,MONEY_COLOR)
	if not draw_icon("heart",Rect2(left-6,top+36,40,38)):
		heart(Vector2(left-3,top+42))
	var health_bar:=Rect2(left+38,top+44,188,20)
	var low:=is_low_health(hp)
	draw_rect(health_bar.grow(2.0),SHADOW)
	draw_rect(health_bar,Color("#1e3528"))
	if hp>0:
		draw_rect(Rect2(health_bar.position, Vector2(health_bar.size.x*float(clampi(hp,0,100))/100.0,health_bar.size.y)),health_fill_color(hp))
		draw_line(health_bar.position+Vector2(0,17),health_bar.position+Vector2(health_bar.size.x*hp/100.0,17),LOW_HEALTH_SHADE if low else HEALTH_SHADE,4.0)
		draw_rect(Rect2(health_bar.position,Vector2(health_bar.size.x*float(clampi(hp,0,100))/100.0,6)),Color(1,1,1,0.35))
	if low:
		draw_rect(health_bar.grow(2.0),LOW_HEALTH_COLOR,false,2.0)
	word(str(hp),left+232,top+62,22,CRITICAL_TEXT if low else INK)
	if low:
		word("LOW",left+266,top+62,18,CRITICAL_TEXT)
	var center:=size.x*0.5
	word(digits(score),center,top+30,56,INK,0.5)
	word("%dx"%streak if streak>0 else "0x",center,top+66,34,COMBO_COLOR if streak>0 else TEXT_DIM,0.5)
	if streak>0:
		var progress:=Rect2(center-45,top+72,90,5)
		draw_rect(progress,SHADOW)
		draw_rect(Rect2(progress.position,Vector2(progress.size.x*streak_band/17.0,progress.size.y)),COMBO_COLOR)
	word("WAVE  %d   /   %02d LEFT"%[wave_number,live_count],center,top+96,18,TEXT_DIM,0.5)
	# Gear panel lives clear of the default left thumb rest at x122.
	var gear:=Rect2(maxf(216,left),size.y-126,169,94)
	rect_border(gear)
	gun(gear.position+Vector2(13,18),weapon,1.25)
	word(str(ammo_count),gear.end.x-12,gear.position.y+41,39,INK if ammo_count>0 else COMBO_COLOR,1.0)
	word(weapon.replace("_"," ").to_upper(),gear.position.x+13,gear.position.y+59,15,TEXT_DIM)
	var slot:=Vector2(gear.position.x+14,gear.position.y+72)
	for key:String in other_arms:
		gun(slot,key,0.63,NEXT_DIM)
		slot.x+=42.0
	if is_instance_valid(game.throw_button):
		var r:=action_bounds(game.throw_button)
		var p:=r.get_center()
		rect_border(Rect2(p-Vector2(38,21),Vector2(76,42)))
		var tint:=INK if grenade_count>0 else TEXT_DIM
		if not draw_icon("grenade",Rect2(p-Vector2(34,19),Vector2(38,38)),tint):
			gren(p-Vector2(27,12),tint)
		word(str(grenade_count),p.x+24,p.y+9,26,tint,0.5)
	if game.switch_button.visible:
		var p:=action_bounds(game.switch_button).get_center()
		rect_border(Rect2(p-Vector2(31,21),Vector2(62,42)))
		if draw_icon("swap",Rect2(p-Vector2(19,19),Vector2(38,38))):
			pass
		else:
			draw_line(p+Vector2(-13,-4),p+Vector2(11,-4),INK,3,true)
			draw_line(p+Vector2(13,5),p+Vector2(-11,5),INK,3,true)
			poly(p,[Vector2(8,-10),Vector2(15,-4),Vector2(8,1)],INK)
			poly(p,[Vector2(-8,0),Vector2(-15,5),Vector2(-8,11)],INK)
	var dash:=action_bounds(game.player_dash.button).get_center()
	rect_border(Rect2(dash-Vector2(34,21),Vector2(68,42)))
	var dash_tint:=INK if dash_fraction==12 else TEXT_DIM
	if not draw_icon("dash",Rect2(dash-Vector2(22,20),Vector2(44,36)),dash_tint):
		poly(dash,[Vector2(-17,-7),Vector2(-11,-7),Vector2(-4,0),Vector2(-11,7),Vector2(-17,7),Vector2(-10,0)],dash_tint)
		poly(dash,[Vector2(-5,-7),Vector2(1,-7),Vector2(8,0),Vector2(1,7),Vector2(-5,7),Vector2(2,0)],dash_tint)
	draw_rect(Rect2(dash+Vector2(-22,12),Vector2(44,3)),SHADOW)
	if dash_fraction>0:
		draw_rect(Rect2(dash+Vector2(-22,12),Vector2(44*dash_fraction/12.0,3)),dash_tint)
	var arc:=action_bounds(arc_button).get_center()
	rect_border(Rect2(arc-Vector2(51,27),Vector2(102,54)),Color("#13252dd9"))
	var arc_tint:=ARC_COLOR if arc_charge>0 else TEXT_DIM
	if not draw_icon("bolt",Rect2(arc-Vector2(46,20),Vector2(34,40)),arc_tint):
		bolt(arc-Vector2(39,15),arc_tint,0.86)
	word("ARC",arc.x-9,arc.y-2,15,arc_tint)
	word("%d/%d"%[arc_charge,arc_limit],arc.x+37,arc.y+16,21,arc_tint,1.0)
