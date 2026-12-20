extends Control
var weapon:=""
var rounds:=-1
var reserve_rounds:=-2
var reloading:=false
var wave:=-1
var opponents:=-1
var rarity:=""
var show_enemies:=false
const LOW_HEALTH_THRESHOLD:=25
const SIDE_SAFE:=36.0
const HUD_BG:=Color("#0b1628ee")
const HUD_LINE:=Color("#344d66")
const INK:=Color("#f7fbff")
const SOFT:=Color("#becfe0")
const COIN:=Color("#ffc966")
const HEALTHY:=Color("#79e3b0")
var hit_points:=100
var armor_points:=0
var armor_limit:=40
var armor_visible:=false
var speed_icon_alpha:=0.0
const SpeedShoeArt := preload("res://levels/speed_shoe_art.gd")
var campaign_bars:=false
var coins:=0
const CRITICAL:=Color("#ffa5a0")
const AMBER:=Color("#ffca73")
const MINT:=Color("#95eacf")
var low_health:=false
var capacity:=0
var next_wave_seconds:=0
var rifle_pickup_notice:=false
var polish_visible:=false
var polish_paused:=false
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func update_reload_status(reserve:int,active:bool)->void:
	if reserve_rounds==reserve and reloading==active:
		return
	reserve_rounds=reserve
	reloading=active
	queue_redraw()

func update_hud(w:String,n:int,o:int,e:int,r:String,s:bool) -> void:
	if weapon==w and rounds==n and wave==o and opponents==e and rarity==r and show_enemies==s:
		return
	weapon=w
	rounds=n
	wave=o
	opponents=e
	rarity=r
	show_enemies=s
	queue_redraw()

func update_combat_polish(hp:int,limit:int,seconds:int,pickup:bool,active:bool)->void:
	var critical:=hp>0 and hp<=LOW_HEALTH_THRESHOLD
	if low_health==critical and capacity==limit and next_wave_seconds==seconds and rifle_pickup_notice==pickup and polish_visible==active:
		return
	low_health=critical
	capacity=limit
	next_wave_seconds=seconds
	rifle_pickup_notice=pickup
	polish_visible=active
	queue_redraw()

func _process(_dt:float)->void:
	var paused:=get_tree().paused
	if paused!=polish_paused:
		polish_paused=paused
		queue_redraw()

func show_polish()->bool:
	return polish_visible and not get_tree().paused

func ammo_warning()->String:
	if not show_polish() or capacity<=0 or rounds<0:
		return ""
	if reloading:
		return "RELOADING"
	if rounds==0:
		return "RELOAD" if weapon=="PISTOL" or reserve_rounds>0 else ""
	return "LOW AMMO" if rounds<=maxi(1,floori(float(capacity)*0.25)) else ""

func update_status(hp:int,cash:int,shield:=0,shield_max:=40,show_armor:=false,show_campaign_bars:=false)->void:
	if hit_points==hp and coins==cash and armor_points==shield and armor_limit==shield_max and armor_visible==show_armor and campaign_bars==show_campaign_bars:
		return
	hit_points=hp
	coins=cash
	armor_points=shield
	armor_limit=shield_max
	armor_visible=show_armor
	campaign_bars=show_campaign_bars
	queue_redraw()

func update_speed_icon(remaining:float)->void:
	var alpha:=1.0 if remaining>0.0 else 0.0
	if remaining>0.0 and remaining<=10.0:
		var phase:=(10.0-remaining) if remaining>5.0 else (5.0-remaining)*3.0
		alpha=1.0 if fposmod(phase,1.0)<0.52 else 0.12
	if alpha!=speed_icon_alpha:
		speed_icon_alpha=alpha
		queue_redraw()

func strip(rect:Rect2,accent:Color)->void:
	draw_rect(rect,HUD_BG)
	draw_rect(Rect2(rect.position,Vector2(rect.size.x,2)),accent)
	draw_rect(Rect2(rect.position+Vector2(0,rect.size.y-1),Vector2(rect.size.x,1)),HUD_LINE)

func place_text(font:Font,at:Vector2,label:String,points:int,tint:Color=INK)->void:
	draw_string(font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tint)

func right_text(font:Font,at:Vector2,label:String,points:int,tint:Color=INK)->void:
	var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	place_text(font,at-Vector2(width,0),label,points,tint)

func centered(font:Font,at:Vector2,label:String,points:int,tint:Color=INK)->void:
	var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	place_text(font,at-Vector2(width*0.5,0),label,points,tint)

func regions()->Array[Rect2]:
	return [Rect2(22,17,335,84),Rect2(size.x*0.5-103.0,17,206,66),Rect2(size.x-210.0,17,188,66)]

func campaign_vital_rects()->Array[Rect2]:
	var start:=regions()[0].position+Vector2(8,12)
	return [Rect2(start,Vector2(282,32)),Rect2(start-Vector2(0,12),Vector2(282,9))]

func _draw_campaign_armor(plate:Rect2)->void:
	# Read the thin blue shield against both dark walls and bright signage.
	draw_rect(plate,Color("#0c2843"))
	draw_rect(plate,Color("#709abd"),false,1.0)
	var width:=278.0*clampf(float(armor_points)/float(maxi(1,armor_limit)),0.0,1.0)
	if width>0.0:
		draw_rect(Rect2(plate.position+Vector2(2,2),Vector2(width,5)),Color("#39a9f4"))
		draw_rect(Rect2(plate.position+Vector2(2,2),Vector2(width,1)),Color("#a6def8"))

func pixel_box(r:Rect2,fill:Color)->void:
	var p:=r.position
	var q:=r.end
	var hull:=PackedVector2Array([p+Vector2(5,0),Vector2(q.x-5,p.y),Vector2(q.x,p.y+5),q-Vector2(0,5),q-Vector2(5,0),Vector2(p.x+5,q.y),Vector2(p.x,q.y-5),p+Vector2(0,5)])
	draw_colored_polygon(hull,fill)
	hull.append(hull[0])
	draw_polyline(hull,Color("#081427"),5,false)
	draw_polyline(hull,Color("#aebdce"),2,false)
	draw_line(p+Vector2(8,3),Vector2(q.x-8,p.y+3),Color(1,1,1,0.35),2.0)

func pixel_heart(pos:Vector2)->void:
	const ROWS:Array[String]=["..OO..OO..",".ORROORRO.","ORhRRRRRRO","ORRRRRRRRO",".ODRRRRDO.","..ODRRDO..","...ODDO...","....OO...."]
	const COLORS:Dictionary={"O":Color("#171124"),"R":Color("#f84046"),"D":Color("#bd1c33"),"h":Color("#ffd7bc")}
	for j in range(ROWS.size()):
		for k in range(ROWS[j].length()):
			var tag:=ROWS[j].substr(k,1)
			if COLORS.has(tag):
				draw_rect(Rect2(pos+Vector2(k*6,j*6),Vector2(6,6)),COLORS[tag])

const DIGITS=["111101101101111","010110010010111","111001111100111","111001111001111","101101111001001","111100111001111","111100111101111","111001010010010","111101111101111","111101111001111"]
func digit_width(count:int,px:int)->int:
	return maxi(0,(count*4-1)*px)

func digits(s:String,p:Vector2,px:int,c:Color)->void:
	var pixels:Array[Rect2]=[]
	for i in s.length():
		var bits:String=DIGITS[int(s.substr(i,1))]
		for j in 15:
			if bits.substr(j,1)=="1":
				pixels.append(Rect2(p+Vector2((i*4+j%3)*px,floori(j/3.0)*px),Vector2(px,px)))
	for r in pixels:
		draw_rect(r.grow(2),Color("#081427"))
	for r in pixels:
		draw_rect(r,c)

func ammo_pixel(p:Vector2)->void:
	draw_rect(Rect2(p+Vector2(3,0),Vector2(6,4)),Color("#fff3b6"))
	draw_rect(Rect2(p+Vector2(1,4),Vector2(10,21)),Color("#ffad30"))
	draw_rect(Rect2(p+Vector2(1,22),Vector2(10,5)),Color("#fff3b6"))
	draw_rect(Rect2(p+Vector2(2,7),Vector2(2,13)),Color("#ffffdf"))

func outlined(font:Font,p:Vector2,s:String,pts:int,tint:Color)->void:
	draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,5,Color("#091323"))
	place_text(font,p,s,pts,tint)

func _draw() -> void:
	if wave<0:
		return
	var font:=get_theme_default_font()
	var boxes:=regions()
	var hp:Vector2=boxes[0].position
	var ammo:Vector2=boxes[2].position
	var critical:=show_polish() and low_health
	var track:=Rect2(hp+Vector2(50,12),Vector2(282,32))
	if campaign_bars:
		var rails:=campaign_vital_rects()
		track=rails[0]
		if armor_visible:
			_draw_campaign_armor(rails[1])
	pixel_box(track,Color("#371329") if campaign_bars else Color("#591c37"))
	var bar:=track.position+Vector2(5,5)
	var fill:=272.0*clampf(float(hit_points)/100.0,0.0,1.0)
	if fill>0:
		draw_rect(Rect2(bar,Vector2(fill,22)),Color("#ff272f") if critical else Color("#ef344c"))
		draw_rect(Rect2(bar,Vector2(fill,3 if campaign_bars else 4)),Color("#ff9399"))
		draw_rect(Rect2(bar+Vector2(0,18),Vector2(fill,4)),Color("#a21b38"))
		for i in range(1,5):
			var marker:=float(i)*272.0/5.0
			if marker<fill:
				if campaign_bars:
					# Reserve the large center area for an uninterrupted red read.
					draw_rect(Rect2(bar+Vector2(floorf(marker),14),Vector2(1,8)),Color("#8b2d42"))
				else:
					draw_rect(Rect2(bar+Vector2(floorf(marker),0),Vector2(2,22)),Color("#761a32"))
	if not campaign_bars:
		pixel_heart(hp)
	if speed_icon_alpha>0.0:
		SpeedShoeArt.draw_icon(self,hp+Vector2(20,98),1.0,speed_icon_alpha)
	var cp:=hp+Vector2(8,66)
	draw_circle(cp+Vector2(8,0),8,Color("#1d1424"))
	draw_circle(cp+Vector2(8,0),6,COIN)
	draw_arc(cp+Vector2(8,0),4,0,TAU,12,Color("#a36c33"),1,false)
	var cash_text:=str(maxi(0,coins))
	outlined(font,cp+Vector2(23,9),cash_text,26,COIN)
	if critical:
		var cash_end:=cp.x+23.0+font.get_string_size(cash_text,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
		outlined(font,Vector2(maxf(hp.x+120.0,cash_end+15.0),hp.y+75.0),"LOW HEALTH",20,CRITICAL)

	var nth:=str(maxi(1,wave))
	digits(nth,Vector2(floorf(size.x*0.5-digit_width(nth.length(),8)*0.5),22),8,INK)
	if show_polish() and show_enemies and opponents==0 and next_wave_seconds>0:
		var s:="NEXT WAVE  %d s" % next_wave_seconds
		var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		outlined(font,Vector2(size.x*0.5-width*0.5,79),s,19,AMBER)

	var grade:Color={"uncommon":Color("#83e795"),"rare":Color("#77c4ff"),"ultra":Color("#b58bff")}.get(rarity.to_lower(),SOFT)
	var warning:=ammo_warning()
	var ammo_tint:=AMBER if not warning.is_empty() else INK if rounds>0 else CRITICAL
	pixel_box(Rect2(ammo,Vector2(188,44)),Color("#141b31ed"))
	for i in 3:
		ammo_pixel(ammo+Vector2(15+i*15,9))
	var rem:=str(maxi(0,rounds))
	digits(rem,ammo+Vector2(176-digit_width(rem.length(),5),10),5,ammo_tint)
	if reserve_rounds>=-1:
		var reserve_text:="∞" if reserve_rounds==-1 else str(reserve_rounds)
		place_text(font,ammo+Vector2(68,28),"/ "+reserve_text,18,SOFT)
	var status:="LOW FUEL" if warning=="LOW AMMO" and weapon=="FLAMETHROWER" else warning
	var s:=weapon if status.is_empty() else weapon+" / "+status
	var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	outlined(font,Vector2(ammo.x+188-width,82),s,20,ammo_tint if not status.is_empty() else grade)
	if width<=240.0:
		# Keep the compact drawing of the equipped weapon and rarity under ammo.
		draw_set_transform(Vector2(ammo.x+181-width-35,68),0.0,Vector2.ONE*0.55)
		draw_weapon(Vector2.ZERO,grade)
		draw_set_transform(Vector2.ZERO)

	if show_polish() and rifle_pickup_notice:
		outlined(font,ammo+Vector2(-25,143),"RIFLE PICKED UP",17,MINT)

func draw_weapon(v:Vector2,c:Color) -> void:
	match weapon:
		"PISTOL":
			draw_rect(Rect2(v,Vector2(45,8)),c)
			draw_colored_polygon(PackedVector2Array([v+Vector2(5,6),v+Vector2(18,6),v+Vector2(14,23),v+Vector2(4,23)]),c)
			draw_rect(Rect2(v+Vector2(17,9),Vector2(13,6)),c,false,2)
		"MINIGUN":
			draw_rect(Rect2(v+Vector2(0,0),Vector2(24,14)),c)
			for y in [0,5,10]:
				draw_rect(Rect2(v+Vector2(21,y),Vector2(35,3)),c)
			draw_rect(Rect2(v+Vector2(48,-2),Vector2(5,16)),c)
			draw_rect(Rect2(v+Vector2(6,14),Vector2(12,9)),c)
		"SNIPER RIFLE":
			draw_rect(Rect2(v+Vector2(2,8),Vector2(33,7)),c)
			draw_rect(Rect2(v+Vector2(32,9),Vector2(25,3)),c)
			draw_rect(Rect2(v+Vector2(53,7),Vector2(7,7)),c)
			draw_rect(Rect2(v+Vector2(10,0),Vector2(24,4)),c)
			draw_rect(Rect2(v+Vector2(15,3),Vector2(3,6)),c)
			draw_rect(Rect2(v+Vector2(27,3),Vector2(3,6)),c)
			draw_rect(Rect2(v+Vector2(12,14),Vector2(7,8)),c)
		"SMG":
			draw_rect(Rect2(v+Vector2(5,4),Vector2(29,11)),c)
			draw_rect(Rect2(v+Vector2(33,6),Vector2(11,5)),c)
			draw_rect(Rect2(v+Vector2(14,13),Vector2(7,15)),c)
			draw_rect(Rect2(v+Vector2(25,13),Vector2(6,10)),c)
			draw_rect(Rect2(v+Vector2(1,8),Vector2(5,11)),c)
		"BURST RIFLE":
			draw_rect(Rect2(v+Vector2(7,8),Vector2(36,7)),c)
			draw_rect(Rect2(v+Vector2(41,9),Vector2(15,4)),c)
			draw_rect(Rect2(v+Vector2(0,9),Vector2(8,8)),c)
			draw_rect(Rect2(v+Vector2(18,14),Vector2(8,10)),c)
			for x in [18,24,30]:
				draw_rect(Rect2(v+Vector2(x,2),Vector2(3,4)),c)
		"HEAVY RIFLE":
			draw_rect(Rect2(v+Vector2(4,6),Vector2(43,11)),c)
			draw_rect(Rect2(v+Vector2(46,8),Vector2(13,7)),c)
			draw_rect(Rect2(v+Vector2(0,7),Vector2(8,14)),c)
			draw_rect(Rect2(v+Vector2(23,16),Vector2(14,9)),c)
			draw_rect(Rect2(v+Vector2(34,2),Vector2(9,5)),c)
		"FLAMETHROWER":
			draw_rect(Rect2(v+Vector2(8,2),Vector2(44,8)),c)
			draw_circle(v+Vector2(16,17),7,c)
			draw_rect(Rect2(v+Vector2(2,10),Vector2(18,8)),c)
			draw_rect(Rect2(v+Vector2(52,0),Vector2(7,11)),c)
		_:
			draw_rect(Rect2(v+Vector2(8,0),Vector2(37,8)),c)
			draw_rect(Rect2(v+Vector2(43,1),Vector2(17,4)),c)
			draw_rect(Rect2(v+Vector2(0,2),Vector2(10,10)),c)
			draw_colored_polygon(PackedVector2Array([v+Vector2(20,6),v+Vector2(31,6),v+Vector2(28,23),v+Vector2(18,23)]),c)
