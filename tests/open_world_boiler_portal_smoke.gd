extends "res://tests/market_block_smoke.gd"
## Exact live Title→Play map. Stage once on the service-yard road. Use native
## joystick for walking, physical E for entry and raw touch on the return prompt.
const OUTSIDE:=Vector3(25.5,0,142)
const ENTRY:=Vector3(92.5,0,95.8)
const RETURN:=Vector3(25.5,0,141.35)
var fails:Array[String]=[]

func need(ok:bool,msg:String)->void:
	if not ok:fails.append(msg)

func e_key()->void:
	for pressed:bool in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=KEY_E
		event.physical_keycode=KEY_E
		event.pressed=pressed
		root.push_input(event,true)

func snap()->Array:
	var actors:Dictionary={}
	for a:Node3D in g.wave_actors:
		actors[a.get_instance_id()]=int(a.get_meta("hp"))
	return [g.player.get_instance_id(),g.night_hud.get_instance_id(),g.wave,g.money,g.health,g.pistol_ammo,g.grenades,g.horde_spawned,actors,g.wave_queue.duplicate(true)]

func journey(dest:int)->bool:
	var lift=g.tower_lift
	if not lift.riding or lift.selecting:return false
	var state:=snap()
	var under_cover:=false
	for f in 160:
		await process_frame
		if lift.floor==dest and lift.curtain.visible and lift.curtain.modulate.a>.9:under_cover=true
		if snap()!=state:return false
		if not lift.riding:break
	return g.tower_floor_id()==dest and under_cover and not lift.riding and not lift.selecting and not lift.curtain.visible

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing and not g.wave_actors.is_empty() and not g.wave_queue.is_empty():break
		await process_frame
	var lift=g.tower_lift
	if not is_instance_valid(lift) or g.wave_actors.is_empty():
		print("FAIL boiler: no lift or live R1 encounter")
		quit(1)
		return
	g.set_process(false)
	g.player.position=Vector3(25.5,0,136)
	g.yaw=0
	g.money=73
	g.health=86
	g.pistol_ammo=8
	g.horde_delay=999.0 # Retain exact roster, without disabling routes/locomotion.
	for a:Node3D in g.wave_actors:a.set_meta("swing",999.)
	need(lift.choices.size()==5 and not lift.request_floor(6),"sixth elevator choice")
	e_key()
	need(not lift.riding and not lift.selecting,"entry accepted away from door")
	need(walk(Vector2(OUTSIDE.x,OUTSIDE.z),360),"walk to street door")
	await process_frame
	var entrance=g.find_child("BoltedDoorSign",true,false)
	need(is_instance_valid(entrance),"physical street sign")
	need(lift.action.is_visible_in_tree() and lift.action.text.contains("BOILER"),"door action")
	var base:=snap()
	e_key()
	if not await journey(6):
		print("FAIL boiler entry: ",fails," pos=",g.player.position," sector=",g.tower_floor_id())
		quit(1)
		return
	var room=g.find_child("OriginalBoilerTunnels",true,false)
	need(is_instance_valid(room) and room.is_visible_in_tree(),"original district missing")
	need(g.player.position.distance_to(ENTRY)<.10 and base==snap(),"arrival lost state")
	need(not g.tower_landing.is_visible_in_tree(),"Arcade drawn in boiler")
	var enemy:Node3D=g.wave_actors[0]
	need(g.tower_actor_active(enemy) and g.tower_floor_valid(enemy.position),"enemy not in boiler")
	var start:=enemy.position
	var range_before:=enemy.position.distance_to(g.player.position)
	for i in 180:
		g.process_wave(1.0/60)
		if enemy.position.distance_to(start)>.23:break
	var pursued:=enemy.position.distance_to(start)
	need(pursued>.23 and enemy.position.distance_to(g.player.position)<range_before and g.tower_floor_valid(enemy.position),"enemy cannot pursue")
	# Probe a foreign sector tag on this actual actor at identical coordinates,
	# so rejection cannot accidentally pass owing to distance or a zero HP pool.
	var previous:int=enemy.get_meta(&"tower_floor_id",6)
	enemy.set_meta(&"tower_floor_id",2)
	var hp:int=enemy.get_meta("hp")
	g.hit_wave_enemy(enemy,enemy.position+Vector3.UP,1)
	need(not g.tower_actor_active(enemy) and int(enemy.get_meta("hp"))==hp,"cross-sector damage")
	enemy.set_meta(&"tower_floor_id",previous)
	g.yaw=0.0
	need(walk(Vector2(ENTRY.x,ENTRY.z-2.2),100),"walk into room")
	await process_frame
	need(not lift.action.visible,"remote exit")
	need(walk(Vector2(ENTRY.x,ENTRY.z),100),"walk to interior door")
	await process_frame
	need(lift.action.is_visible_in_tree() and lift.action.text.contains("EXIT"),"return prompt")
	var p:Vector2=lift.action.get_global_rect().get_center()
	tap(4,p,true)
	tap(4,p,false)
	var returned:bool=await journey(1)
	need(returned and g.player.position.distance_to(RETURN)<.12 and g==current_scene,"touch return")
	need(is_instance_valid(room) and not room.is_visible_in_tree(),"room visible on street")
	need(base==snap(),"lost HP/cash/ammo/queue on round trip")
	var distances:Array[float]=[]
	for a:Node3D in g.wave_actors:
		var dist:=a.position.distance_to(RETURN)
		distances.append(dist)
		need(g.tower_actor_active(a) and not a.has_meta(&"tower_prior_visibility") and not a.has_meta(&"boiler_transfer_retry") and dist<=24.01,"return actor outside local sector: "+str(dist))
	# Simulate precisely the parked record used when all yard sites are briefly
	# occupied. The subsequent real director update must recover the same actor.
	enemy.set_meta(&"tower_floor_id",6)
	enemy.set_meta(&"tower_prior_visibility",true)
	enemy.set_meta(&"boiler_transfer_retry",g.tick)
	enemy.hide()
	enemy.position=ENTRY
	for f in 90:
		g._process(1./60.)
		if g.tower_actor_active(enemy) and not enemy.has_meta(&"boiler_transfer_retry"):break
	need(g.tower_actor_active(enemy) and not enemy.has_meta(&"boiler_transfer_retry") and not enemy.has_meta(&"tower_prior_visibility") and enemy.position.distance_to(RETURN)<=24.01,"parked retry never recovered same actor in yard")
	print("BOILER PORTAL: input=E/touch entry=",ENTRY," return=",g.player.position," pursuit=",pursued," yard_distances=",distances," failures=",fails)
	quit(0 if fails.is_empty() else 1)
