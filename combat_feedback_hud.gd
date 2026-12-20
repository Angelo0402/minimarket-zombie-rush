extends Control

const HIT_TTL:=0.60
const RECAP_TTL:=5.0
# The Night final card sits between the wave line and the +SCORE safe region.
const NIGHT_FINAL_TOP:=130.0
const NIGHT_FINAL_BOTTOM:=184.0
const CORAL:=Color("#ff9b98")
const MINT:=Color("#a3ebc9")
const GOLD:=Color("#ffe19b")
var game
var source:=Vector3.INF
var cue_until:=-1.0
var direction:=Vector2.ZERO
var cue_at:=Vector2.INF
var recap_until:=-1.0
var recap_eliminations:=0
var recap_waves:=0
var recap_coins:=0
var recap_active:=false
var night_final_recap:=false
var night_final_title:=""
const POPUP_TTL:=0.95
const POPUP_MAX:=14
var popups:Array=[]

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func show_hit(world_source:Vector3)->void:
	source=world_source
	cue_until=game.tick+HIT_TTL

func popup_label(kind:String,value:int)->String:
	# Score and cash are separate. A cash label always reflects a wallet credit.
	return "+$%d" % value if kind=="cash" else "+%d" % value

func show_kill_popup(world_pos:Vector3,score_points:int)->void:
	# Minigore feel: floating score at kill spot, rises and fades. No $ here.
	_add_popup(world_pos,"score",score_points)

func show_cash_popup(world_pos:Vector3,value:int)->void:
	# Call only when a coin, direct kill, or board repair actually paid.
	_add_popup(world_pos,"cash",value)

func _add_popup(world_pos:Vector3,kind:String,value:int)->void:
	if not is_instance_valid(game) or value<=0:
		return
	popups.append({"pos":world_pos+Vector3.UP*1.6,"kind":kind,"value":value,"label":popup_label(kind,value),"born":game.tick,"drift":randf_range(-14.0,14.0)})
	while popups.size()>POPUP_MAX:
		popups.pop_front()
	queue_redraw()

func popup_alpha(age:float)->float:
	return clampf(1.0-age/POPUP_TTL,0.0,1.0)

func show_clear(defeats:int,waves:int)->void:
	recap_eliminations=defeats
	recap_waves=waves
	recap_until=game.tick+RECAP_TTL

func gameplay_visible()->bool:
	return is_instance_valid(game) and is_visible_in_tree() and not get_tree().paused and not game.changing_map and not game.intro_playing and not game.resetting_run and game.health>0

func direction_for(world_source:Vector3)->Vector2:
	if not is_instance_valid(game) or not is_instance_valid(game.player) or not is_instance_valid(game.camera) or not world_source.is_finite():
		return Vector2.ZERO
	var camera:Camera3D=game.camera
	var from:Vector3=game.player.global_position
	var offset:=world_source-from
	offset.y=0.0
	if offset.length_squared()<0.0001:
		return Vector2.ZERO
	var body:=from+Vector3.UP
	var attack:=body+offset
	if not camera.is_position_behind(attack) and not camera.is_position_behind(body):
		var pixel:=camera.unproject_position(attack)-camera.unproject_position(body)
		if pixel.length_squared()>0.0001:
			return pixel.normalized()
	# Perspective sources behind the lens must not inherit flipped projection coordinates.
	var right:=camera.global_basis.x
	var toward:=-camera.global_basis.z
	right.y=0.0
	toward.y=0.0
	return Vector2(offset.dot(right.normalized()),-offset.dot(toward.normalized())).normalized()

func clear_of_pads(at:Vector2)->bool:
	if game.touch_id>=0 and at.distance_to(game.touch_start)<103.0:
		return false
	if at.distance_to(game.fire_button_center())<111.0:
		return false
	return true

func cue_position(where:Vector2)->Vector2:
	if where.is_zero_approx():
		return Vector2.INF
	var center:=size*0.5
	var ray:=Vector2(where.x*156.0,where.y*120.0)
	for multiplier in [1.0,1.24,0.84]:
		var at:Vector2=center+ray*float(multiplier)
		if clear_of_pads(at):
			return at
	return Vector2.INF

func _process(_dt:float)->void:
	var allowed:=gameplay_visible()
	var next:=direction_for(source) if allowed and game.tick<cue_until else Vector2.ZERO
	var at:=cue_position(next)
	var recap:bool=allowed and game.wave_cleared and game.tick<recap_until
	var coins:int=game.money if recap else 0
	if not popups.is_empty():
		popups=popups.filter(func(p): return game.tick-float(p["born"])<POPUP_TTL)
		queue_redraw()
	var finale:bool=recap and game.night_district and not game.has_next_district()
	var title:String=""
	if finale and game.banner.visible and game.banner_left>0.0:
		title=game.banner.text
	if next.is_equal_approx(direction) and at==cue_at and recap==recap_active and coins==recap_coins and finale==night_final_recap and title==night_final_title:
		return
	direction=next
	cue_at=at
	recap_active=recap
	recap_coins=coins
	night_final_recap=finale
	night_final_title=title
	queue_redraw()

func recap_rect()->Rect2:
	var x:=size.x*0.5-220.0
	if night_final_recap:
		var top:=NIGHT_FINAL_TOP if not night_final_title.is_empty() else 150.0
		return Rect2(x,top,440,NIGHT_FINAL_BOTTOM-top)
	return Rect2(x,144.0,440,46)

func _draw()->void:
	if cue_at.is_finite():
		var edge:=Vector2(-direction.y,direction.x)
		var points:=PackedVector2Array([cue_at+direction*13.0,cue_at-direction*9.0+edge*12.0,cue_at-direction*4.0,cue_at-direction*9.0-edge*12.0])
		var outline:=PackedVector2Array(points)
		outline.append(points[0])
		draw_polyline(outline,Color("#351f29f5"),5.0,true)
		draw_colored_polygon(points,CORAL)
	if is_instance_valid(game) and is_instance_valid(game.camera):
		var font2:=get_theme_default_font()
		for p in popups:
			var age:float=game.tick-float(p["born"])
			var alpha:=popup_alpha(age)
			if alpha<=0.0 or game.camera.is_position_behind(p["pos"]):
				continue
			var at2:Vector2=game.camera.unproject_position(p["pos"])+Vector2(float(p["drift"])*age,-64.0*age)
			var label:String=str(p.get("label",popup_label(str(p.get("kind","score")),int(p["value"]))))
			var cash:bool=str(p.get("kind","score"))=="cash"
			var big:bool=int(p["value"])>=(25 if cash else 250)
			var pts:=40 if big else 30
			var col:=(Color(1.0,0.85,0.25,alpha) if big else Color(0.55,1.0,0.45,alpha)) if cash else (Color(0.64,0.92,0.79,alpha) if big else Color(0.92,1.0,0.96,alpha))
			draw_string(font2,at2+Vector2(2,2),label,HORIZONTAL_ALIGNMENT_CENTER,120,pts,Color(0.05,0.08,0.05,alpha*0.9))
			draw_string(font2,at2,label,HORIZONTAL_ALIGNMENT_CENTER,120,pts,col)
	if recap_active:
		var slab:=recap_rect()
		var origin:=slab.position
		var font:=get_theme_default_font()
		# Night-D9 title is redrawn above the stats in the same opaque card,
		# but only for the original banner's lifetime. The source Label stays
		# unmodified under this card; no change to either scheduler.
		draw_rect(slab,Color("#0b1628") if night_final_recap else Color("#0b1628ee"))
		draw_rect(Rect2(origin,Vector2(440,2)),MINT)
		var stats_top:=150.0 if night_final_recap else origin.y
		var stats_origin:=Vector2(origin.x,stats_top)
		draw_rect(Rect2(stats_origin+Vector2(125,8),Vector2(1,22)),Color("#344d66"))
		draw_rect(Rect2(stats_origin+Vector2(289,8),Vector2(1,22)),Color("#344d66"))
		var stats_baseline:=27.0 if night_final_recap else 32.0
		draw_string(font,stats_origin+Vector2(11,stats_baseline),"%d WAVES" % recap_waves,HORIZONTAL_ALIGNMENT_LEFT,-1,24,MINT)
		draw_string(font,stats_origin+Vector2(139,stats_baseline),"%d DEFEATED" % recap_eliminations,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#f7fbff"))
		draw_string(font,stats_origin+Vector2(304,stats_baseline),"%d COINS" % recap_coins,HORIZONTAL_ALIGNMENT_LEFT,-1,24,GOLD)
		if night_final_recap and not night_final_title.is_empty():
			var title_pt:=26
			var span:=font.get_string_size(night_final_title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_pt).x
			if span>414.0:
				title_pt=maxi(16,floori(float(title_pt)*414.0/span))
				span=font.get_string_size(night_final_title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_pt).x
			draw_string(font,Vector2(size.x*0.5-span*0.5,153.0),night_final_title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_pt,Color("#f7fbff"))
