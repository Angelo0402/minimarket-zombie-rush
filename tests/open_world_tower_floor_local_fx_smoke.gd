extends SceneTree
## Raw Title→Play and production lift, fuse and pickup clocks. Staging freezes
## only the director while the lift tweens; pickup checks use the game's loop.
var g
var errors:Array[String]=[]
const PANEL:=Vector3(57.2,0,84)
const LOOT:=Vector3(59.5,0,85.8)

func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
	if not ok:errors.append(label)

func ride(to:int)->bool:
	if not g.tower_lift.request_floor(to):return false
	for i in 180:
		await process_frame
		if not g.tower_lift.riding:return g.tower_floor_id()==to
	return false

func enemy_hp()->Dictionary:
	var hp:Dictionary={}
	for a in g.wave_actors:
		if is_instance_valid(a):hp[a.get_instance_id()]=a.get_meta("hp")
	return hp

func run():
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 900:
		if not g.intro_playing and not g.wave_actors.is_empty():break
		await process_frame
	g.set_process(false)
	g.player.position=Vector3(14.5,0,84)
	if not await ride(2):print("FLOOR_LOCAL_FX no Arcade");quit(1);return
	g.spawn_wave_coin(LOOT,17)
	g.spawn_ammo_drop(LOOT)
	g.spawn_speed_pickup(LOOT)
	g.blood_pool(LOOT)
	var coin:Node3D=g.drops.back()
	var ammo:Node3D=g.ammo_drops.back()
	var speed:Node3D=g.speed_pickup
	var stain:Node3D=g.blood_marks.back()
	var objects:Array[Node3D]=[coin,ammo,speed,stain]
	for n in objects:check(n.visible and n.get_meta(&"tower_scene_floor",0)==2,"incorrect initial floor")
	g.pistol_ammo=1
	g.ammo=1
	var wallet:int=g.money
	# Positive fuse control: an ordinary grenade detonates if we don't travel.
	var before:int=g.fx.blasts
	g.fx.grenade(LOOT+Vector3.UP,Vector3(150,0,150))
	for i in 48:await process_frame
	check(g.fx.blasts==before+1,"same-trip grenade did not detonate")
	var hp=enemy_hp()
	check(not hp.is_empty(),"missing live target")
	var a:Node3D=g.wave_actors.front()
	# The physical rooms reuse coordinates: the fuse would be live here just
	# after arrival unless its origin trip is checked. No game._process in ride.
	var at:Vector3=a.position
	g.fx.grenade(at+Vector3.UP,at)
	var marker:Node3D=g.fx.get_child(-1)
	if not await ride(3):print("FLOOR_LOCAL_FX no F3");quit(1);return
	for i in 48:await process_frame
	check(not is_instance_valid(marker) and g.fx.blasts==before+1 and enemy_hp()==hp,"old fuse affected new trip")
	for n in objects:check(not n.is_visible_in_tree(),"F2 artifact visible on F3")
	g.player.position=LOOT
	g._process(1.0/60.0)
	check(g.money==wallet and g.pistol_ammo==1 and g.speed_boost_left==0 and g.drops.has(coin) and g.ammo_drops.has(ammo) and g.speed_pickup==speed,"F3 collected F2 items")
	g.player.position=PANEL
	if not await ride(2):print("FLOOR_LOCAL_FX no F2 return");quit(1);return
	for n in objects: check(n.is_visible_in_tree(),"F2 artifact absent on return")
	g.player.position=LOOT
	g._process(1.0/60.0)
	check(g.money==wallet+17 and g.pistol_ammo>1 and g.speed_boost_left>0 and not g.drops.has(coin) and not g.ammo_drops.has(ammo) and not is_instance_valid(g.speed_pickup) and stain.is_visible_in_tree(),"F2 pickup/visibility after return")
	print("FLOOR_LOCAL_FX 2→3→2 blast_count=",g.fx.blasts-before," money_delta=",g.money-wallet," pistol=",g.pistol_ammo," boost=",g.speed_boost_left," errors=",errors)
	quit(0 if errors.is_empty() else 1)
