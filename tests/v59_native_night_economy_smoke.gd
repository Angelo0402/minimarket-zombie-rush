extends SceneTree
## Run with Godot 4.8 --fixed-fps 30. Native windows exercise the same inputs.
## D9 loaded directly from a fresh process; no actor, health, coin, clock,
## checkpoint, score or wave edits. The steering helper reads game state.
const RATE:=30
const NIGHT=preload("res://levels/night_combat.gd")
var g
var starts:Array[Vector2]=[]
var previous:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var goal:Node3D
var last_direction:=Vector3.ZERO
var out:=""
var passed:=true
var frame:=0

func _initialize()->void:
	run.call_deferred()

func check(id:String,ok:bool)->void:
	print("V59 ",id," ",ok)
	passed=passed and ok

func live()->bool:
	return current_scene==g and is_instance_valid(g) and not g.resetting_run and g.health>0

func screenshot(name:String)->void:
	if DisplayServer.get_name()=="headless" or out.is_empty():
		return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	check(name+"@"+str(im.get_size()),im.save_png(out.path_join(name+".png"))==OK)

func click(b:Button)->void:
	var at:=b.get_global_rect().get_center()
	var m:=InputEventMouseMotion.new()
	m.position=at
	m.global_position=at
	root.push_input(m,true)
	for down in [true,false]:
		var evt:=InputEventMouseButton.new()
		evt.button_index=MOUSE_BUTTON_LEFT
		evt.position=at
		evt.global_position=at
		evt.pressed=down
		root.push_input(evt,true)

func press(id:int, down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=starts[id]
	e.pressed=down
	root.push_input(e,true)
	previous[id]=e.position
func drag(id:int, direction:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=starts[id]+direction*82.0
	e.relative=e.position-previous[id]
	root.push_input(e,true)
	previous[id]=e.position
func screen(flat:Vector3)->Vector2:
	var right:Vector3=g.camera.global_transform.basis.x
	var down:Vector3=-g.camera.global_transform.basis.y
	return Vector2(right.dot(flat),down.dot(flat)).normalized()

func shot_heading(delta:Vector3)->Vector3:
	var r:=delta.length()
	if r<=0.49: return delta.normalized()
	return delta.normalized().rotated(Vector3.UP, asin(0.43/r))

func choose_target(p:Vector3)->Node3D:
	var best:Node3D
	var best_rating:=-INF
	for actor:Node3D in g.wave_actors:
		if not is_instance_valid(actor):continue
		var delta:=actor.position-p
		var range_m:=delta.length()
		if range_m<0.25 or range_m>18.0:continue
		var heading:=shot_heading(delta)
		var origin:=p+Vector3.UP*1.03+heading*0.47+heading.cross(Vector3.UP)*0.43
		if not g.night_combat.sight_clear(g,origin,actor.position+Vector3.UP*1.03):continue
		var rating:=8.0-range_m+(-0.30 if actor.get_meta("kind")=="brute" else 0.07 if actor.get_meta("kind")=="runner" else 0.0)
		if actor==goal:rating+=0.9
		if rating>best_rating:
			best_rating=rating
			best=actor
	return best

func choose_move(p:Vector3,seek_money:bool)->Vector3:
	var min_enemy:=INF
	for a:Node3D in g.wave_actors: min_enemy=minf(min_enemy,p.distance_to(a.position))
	var destination:=Vector3(0,0,9.5)
	var coin_best:=7.0
	for drop:Node3D in g.drops:
		var dist:=p.distance_to(drop.position)
		if dist>=coin_best:continue
		var reach:=INF
		for a:Node3D in g.wave_actors:reach=minf(reach,drop.position.distance_to(a.position))
		if seek_money and reach>1.35 and dist<coin_best:
			coin_best=dist
			destination=drop.position
	var best:=Vector3.ZERO
	var highest:=-INF
	for j in range(16):
		var angle:=TAU*float(j)/16.0
		var vec:=Vector3(cos(angle),0,sin(angle))
		var probe:Vector3=g.constrain_move(p,p+vec*1.65)
		var delta:=probe-p
		if delta.length()<1.05:continue
		var clearance:=INF
		var hazard:=0.0
		for a:Node3D in g.wave_actors:
			var gap:=probe.distance_to(a.position)
			clearance=minf(clearance,gap)
			hazard+=maxf(0.0,3.5-gap)*0.45
		var objective:=((p-destination).length()-(probe-destination).length())*(1.35 if coin_best<7.0 else 0.54)
		var engage:=0.0
		if is_instance_valid(goal):
			var range_m:=probe.distance_to(goal.position)
			engage=-absf(range_m-4.0)*0.34
			if not g.night_combat.sight_clear(g,probe+Vector3.UP,goal.position+Vector3.UP):engage-=1.45
		var score:=minf(clearance,4.8)*1.31-hazard+objective+engage+vec.dot(last_direction)*0.86
		if score>highest:
			highest=score
			best=vec
	return best


func turn_and_move(fire:bool,seek_money:bool)->void:
	var p:Vector3=g.player.position
	if frame%6==0:
		goal=choose_target(p) if fire else null
		last_direction=choose_move(p,seek_money)
		drag(0,screen(last_direction))
	if fire and is_instance_valid(goal):
		drag(1,screen(shot_heading(goal.position-p)))
	elif fire:
		drag(1,Vector2.ZERO)
	frame+=1

func token_map()->Dictionary:
	var current:Dictionary={}
	for token:Node3D in g.drops:
		if is_instance_valid(token):
			current[token.get_instance_id()]={"value":int(token.get_meta("value",0)),"at":token.position}
	return current

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
	if Engine.max_fps>0 and Engine.max_fps<RATE:
		print("V59 unsupported render cap")
		quit(2)
		return
	if DisplayServer.get_name()=="headless":
		root.size=Vector2i(1170,540)
	seed(51030)
	if change_scene_to_file("res://levels/night_district.tscn")!=OK:
		quit(2)
		return
	await scene_changed
	g=current_scene
	g.set_camera_mode(true)
	await process_frame
	var start_tick:float=g.tick
	var clock_start:float=g.tick
	await process_frame
	if absf(float(g.tick)-clock_start-1.0/RATE)>0.005:
		print("V59 run with --fixed-fps 30; observed Δ=",float(g.tick)-clock_start)
		quit(2)
		return
	var initial:int=g.wave_actors.size()
	var queued_start:int=g.wave_queue.size()
	var total:int=initial+queued_start
	check("fresh D9 pistol, zero money, no existing score",g.night_district and g.top_down and not g.using_rifle and g.special_weapon.is_empty() and g.money==0 and g.night_combat.score==0)
	check("initial horde and real reserve",initial==NIGHT.OPENERS and total==18 and queued_start>0)
	var size_px:=root.get_visible_rect().size
	starts=[size_px*Vector2(0.22,0.64),size_px*Vector2(0.67,0.64)]
	press(0,true)
	var cap_seen:=false
	var cap_under:=true
	var cap_time:=0.0
	var cap_reserve:=0
	for i in range(RATE*7):
		if not live(): break
		turn_and_move(false,false)
		await process_frame
		var count:int=g.wave_actors.size()
		cap_under=cap_under and count<=NIGHT.MAX_ACTIVE and count+g.wave_queue.size()==total
		if count==NIGHT.MAX_ACTIVE and not g.wave_queue.is_empty():
			cap_seen=true
			cap_time=g.tick-start_tick
			cap_reserve=g.wave_queue.size()
			break
	check("natural reinforcements reach cap, keep reserve, never exceed",cap_seen and cap_under and live())
	print("V59 crowd sec=",cap_time," active=",g.wave_actors.size()," reserve=",cap_reserve)
	await screenshot("01_Natural_Crowd")
	if not live():
		quit(1)
		return

	press(1,true)
	var moves_shots:=0
	var pickup_verified:=false
	var live_drop:=false
	var drop_tick:=-1.0
	var first_kill_tick:=-1.0
	var paid:=0
	var coin_releases:=0
	var cap_combat:=true
	for i in range(RATE*30):
		if not live(): break
		var before:=token_map()
		var cash:int=g.money
		var ammo:int=g.pistol_ammo
		var old_pos:Vector3=g.player.position
		turn_and_move(true,true)
		await process_frame
		cap_combat=cap_combat and g.wave_actors.size()<=NIGHT.MAX_ACTIVE
		if g.pistol_ammo<ammo and old_pos.distance_to(g.player.position)>0.004:
			moves_shots+=1
		if first_kill_tick<0.0 and g.night_combat.kills>0:
			first_kill_tick=g.tick
		var after:=token_map()
		for id in after:
			if not before.has(id) and not live_drop and g.night_combat.kills>0:
				live_drop=true
				drop_tick=g.tick
		if g.money>cash and old_pos.distance_to(g.player.position)>0.004:
			var sum:=0
			for id in before:
				if not after.has(id):
					var receipt:Dictionary=before[id]
					var at:Vector3=receipt.at
					if at.distance_to(g.player.position)<1.18:
						sum+=int(receipt.value)
						coin_releases+=1
			if sum>0 and sum==g.money-cash:
				pickup_verified=true
				paid=sum
				await screenshot("02_Real_Coin_Pickup")
		if pickup_verified and live_drop and g.night_combat.combo_left>1.0:
			break
	check("real dual touch moves and pistol fires",moves_shots>0 and g.arcade_weapon_xp.status("pistol").xp+g.arcade_weapon_xp.status("pistol").level>1)
	check("body drop appears after an actual kill",live_drop and first_kill_tick>=0.0 and drop_tick-first_kill_tick>=0.40)
	check("walking over observed dropped coin pays its exact value",pickup_verified and paid>0)
	check("horde remains bounded during combat and player survived",cap_combat and live())
	print("V59 coin first_kill=",first_kill_tick," first_visible_drop=",drop_tick," exact_pickup=",paid," coins_removed=",coin_releases," move_and_fire=",moves_shots)
	press(1,false)
	if not live():
		quit(1)
		return

	# Let any already legitimately fired rounds resolve before timing a quiet combo.
	for i in range(RATE):
		if g.shots_in_flight.is_empty() or not live(): break
		turn_and_move(false,false)
		await process_frame
	press(0,false)
	var remaining:float=g.night_combat.combo_left
	var kills_at_pause:int=g.night_combat.kills
	var score_at_pause:int=g.night_combat.score
	var peak:int=g.night_combat.peak_combo
	check("live combo before pause, no outstanding shots",live() and g.night_combat.combo>0 and remaining>0.5 and g.shots_in_flight.is_empty())
	click(g.pause_panel.start_button)
	await process_frame
	var t_pause:float=g.tick
	remaining=g.night_combat.combo_left
	for p in range(RATE*2):
		await process_frame
	check("real pause freezes the live combo and game clock",paused and is_equal_approx(float(g.tick),t_pause) and is_equal_approx(float(g.night_combat.combo_left),remaining))
	click(g.pause_panel.resume_button)
	await process_frame
	check("actual resume button",not paused)
	press(0,true)
	var expiry_start:float=g.tick
	var ttl_at_resume:float=g.night_combat.combo_left
	for i in range(ceili(NIGHT.COMBO_SECONDS*RATE)+RATE):
		if g.night_combat.combo==0 or not live(): break
		turn_and_move(false,false)
		await process_frame
	var expired_after:float=g.tick-expiry_start
	check("combo expires by unpaused elapsed ticks, not count of renders",live() and g.night_combat.combo==0 and g.night_combat.combo_left<=0.001 and absf(expired_after-ttl_at_resume)<0.11)
	check("expiry retains score, peak, and all genuine kills",g.night_combat.score==score_at_pause and g.night_combat.kills==kills_at_pause and g.night_combat.peak_combo==peak)
	await screenshot("03_Expired_Combo")
	print("V59 expiry sec=",expired_after," remaining_at_resume=",ttl_at_resume," peak=",peak," total_coins=",g.money)
	press(0,false)
	quit(0 if passed else 1)
