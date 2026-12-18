extends SceneTree
## Godot 4.8, after import: --fixed-fps 30 --script res://tests/v72_night_reward_touch_smoke.gd -- . elite
## One fresh process per walker/brute/elite; the first argument is the native proof directory.
## Isolated D9 enemy staging; original damage and rewards, no injected loot.
const RATE:=30
var g
var starts:Array[Vector2]=[]
var previous:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var out:=""
var passed:=true

func _initialize()->void:
	run.call_deferred()

func check(id:String,ok:bool)->void:
	print("REWARD ",id," ",ok)
	passed=passed and ok

func screenshot(name:String)->void:
	if DisplayServer.get_name()=="headless" or out.is_empty():
		return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	check(name+"@"+str(im.get_size()),im.save_png(out.path_join(name+".png"))==OK)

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

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1] in ["walker","brute","elite"]:
		quit(2)
		return
	out=args[0]
	var kind:String=args[1]
	if DisplayServer.get_name()=="headless": root.size=Vector2i(1170,540)
	seed(51030)
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	g=current_scene
	g.set_camera_mode(true)
	await process_frame
	for actor:Node3D in g.wave_actors: actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.player.position=Vector3(0,0,14)
	g.spawn_wave_actor("brute" if kind=="elite" else kind,Vector3(0,0,9.5),0)
	var foe:Node3D=g.wave_actors.back()
	if kind=="elite": g.night_combat.equip_elite(g,foe)
	var expected_hp:int={"walker":3,"brute":8,"elite":9}[kind]
	check("original enemy HP",foe.get_meta("hp")==expected_hp)
	var value:int={"walker":10,"brute":25,"elite":40}[kind]
	var n:int=g.night_combat.kills
	var starting_score:int=g.night_combat.score
	var cash:int=g.money
	var ammo:int=g.pistol_ammo
	var sz:=root.get_visible_rect().size
	starts=[sz*Vector2(.22,.64),sz*Vector2(.67,.64)]
	await process_frame
	press(1,true)
	for i in range(300):
		if not g.wave_actors.has(foe): break
		drag(1,screen(shot_heading(foe.position-g.player.position)))
		await process_frame
	press(1,false)
	var killed_at:float=g.tick
	var kill_score:int=g.night_combat.score
	check("score advances at the kill, separately from cash",kill_score==starting_score+value*10 and g.money==cash)
	check("projectile kill before money or coin",not g.wave_actors.has(foe) and g.night_combat.kills==n+1 and g.pistol_ammo<ammo and g.money==cash and g.drops.is_empty())
	await screenshot(kind+"-1-kill")
	for i in range(25):
		if not g.drops.is_empty(): break
		await process_frame
	check("one physical token after fall",g.drops.size()==1 and g.money==cash and g.tick-killed_at>=.40)
	if g.drops.size()!=1:
		quit(1)
		return
	var token:Node3D=g.drops[0]
	var token_pos:=token.position
	check("exact token denomination",int(token.get_meta("value"))==value)
	await screenshot(kind+"-2-drop")
	press(0,true)
	for i in range(35):
		if not is_instance_valid(token) or not g.drops.has(token): break
		drag(0,screen((token_pos-g.player.position)*Vector3(1,0,1)))
		await process_frame
	press(0,false)
	check("real movement paid exact cash", (not is_instance_valid(token) or not g.drops.has(token)) and g.money==cash+value and g.player.position.distance_to(token_pos)<1.2)
	await screenshot(kind+"-3-collect")
	for i in range(9): await process_frame
	check("no repeat payment",g.money==cash+value and g.night_combat.kills==n+1 and g.night_combat.score==kill_score)
	print("REWARD ",kind," denomination=",value," ammo spent=",ammo-g.pistol_ammo," cash=",cash,"->",g.money)
	quit(0 if passed else 1)
