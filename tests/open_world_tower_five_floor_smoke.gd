extends SceneTree
## Actual Title→Play and lift tweens; stage at the street panel once. Freeze only
## director ticks during this short identity audit so an unrelated spawn cannot
## disguise a missing/duplicated actor. This is not rendered/device evidence.
var g
var errors:Array[String]=[]
const UPPER := Vector3(57.2,0,84)
const STREET := Vector3(14.5,0,84)

func _initialize()->void: call_deferred("run")

func check(ok:bool,what:String)->void:
	if not ok: errors.append(what)

func snapshot()->Array:
	var hp:Dictionary={}
	for a in g.wave_actors:
		var id:int=a.get_instance_id()
		check(not hp.has(id),"duplicate actor")
		hp[id]=int(a.get_meta("hp"))
	return [hp,g.wave_queue.duplicate(),g.wave,g.horde_spawned,g.health,g.money,g.pistol_ammo,g.grenades]

func walk_to(goal:Vector3,limit:=200)->bool:
	for i in limit:
		var p:Vector3=g.player.position
		if p.distance_to(goal)<.015:return true
		var next:Vector3=g.constrain_move(p,p.move_toward(goal,.09))
		if next.distance_squared_to(p)<.0000001:return false
		g.player.position=next
	return false

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1200:
		if not g.intro_playing and not g.wave_actors.is_empty() and not g.wave_queue.is_empty():break
		await process_frame
	var lift=g.tower_lift
	if not is_instance_valid(lift) or not lift.has_method("request_floor") or not g.has_method("tower_floor_id") or not g.has_method("tower_floor_valid") or not g.has_method("tower_floor_solids"):
		print("FAIL five-floor selector missing on live Title→Play")
		quit(1)
		return
	var wounded:=false
	for frame in 180:
		for a in g.wave_actors:
			var hp:int=a.get_meta("hp")
			if hp>1 and not a.has_meta(&"d1_ground_elapsed"):
				g.hit_wave_enemy(a,a.position+Vector3.UP,1)
				wounded=int(a.get_meta("hp"))==hp-1
				if wounded:break
		if wounded:break
		await process_frame
	g.set_process(false)
	check(wounded and not g.wave_queue.is_empty(),"missing wounded live actor or pending queue")
	g.money=67
	g.grenades=1
	g.pistol_ammo=6
	var state:=snapshot()
	var player=g.player
	var hud=g.night_hud
	check(g.tower_floor_id()==1 and lift.floor==1 and not lift.request_floor(2),"street out-of-range")
	g.player.position=STREET
	var floor_ids:Dictionary={}
	var reached:Array[int]=[1]
	for dest:int in [2,3,4,5,1]:
		var prev:int=lift.floor
		lift.action.pressed.emit()
		check(lift.selecting and lift.selector.visible and lift.choices.size()==5 and lift.choices[prev-1].disabled,"floor picker F%d"%prev)
		lift.cancel_selector()
		check(not lift.selecting and not lift.selector.visible and lift.floor==prev,"cancel changed floor")
		check(not lift.request_floor(0) and not lift.request_floor(6) and not lift.request_floor(prev),"invalid/same floor")
		lift.action.pressed.emit()
		lift.choices[dest-1].pressed.emit()
		if not lift.riding:
			errors.append("request rejected %d→%d"%[prev,dest])
			break
		check(lift.riding and lift.curtain.visible and not lift.request_floor(dest),"double request during ride")
		var covered:=false
		for frame in 180:
			await process_frame
			if lift.floor==dest and lift.curtain.visible and lift.curtain.modulate.a>.95:covered=true
			if not lift.riding:break
		var after:Vector3=g.player.position
		lift._arrive(prev,dest,lift.trip-1)
		check(g.player.position==after and lift.floor==dest,"stale arrival")
		reached.append(lift.floor)
		check(covered and not lift.riding and not lift.curtain.visible,"curtain/arrival F%d"%dest)
		check(g.tower_floor_id()==dest and lift.floor==dest and lift.upstairs==(dest!=1),"wrong state F%d"%dest)
		check(current_scene==g and g.player==player and hud==g.night_hud and snapshot()==state,"lost/replaced run F%d"%dest)
		var visible_floors:Array[int]=[]
		for n:int in range(2,6):
			var room:Node3D=g.tower_floor_nodes.get(n)
			check(is_instance_valid(room),"missing F%d model"%n)
			if is_instance_valid(room):
				floor_ids[room.get_instance_id()]=true
				if room.is_visible_in_tree():visible_floors.append(n)
		check(visible_floors==([] if dest==1 else [dest]),"ambiguous room visibility "+str(visible_floors))
		if dest==1:
			check(g.player.position.distance_to(STREET)<.2,"wrong exit")
			continue
		check(g.player.position.distance_to(UPPER)<.2,"wrong lift arrival")
		for actor in g.wave_actors:
			check(g.tower_actor_active(actor) and g.tower_floor_valid(actor.position),"unreachable encounter F%d"%dest)
		check(not g.tower_floor_solids().is_empty(),"missing floor walls")
		check(walk_to(Vector3(59.5,0,84)) and not lift.request_floor(1),"out-of-range interior")
		check(not walk_to(Vector3(159.5,0,84),1300) and g.player.position.x<90,"unbounded interior")
		check(walk_to(UPPER,500),"could not walk back to panel")
	check(floor_ids.size()==4 and reached==[1,2,3,4,5,1],"missing unique floors")
	check(walk_to(Vector3(9,0,84)) and walk_to(Vector3(6,0,84)),"street exit obstructed")
	print("FIVE_FLOOR route=",reached," liveactors=",state[0]," queued=",state[1]," errors=",errors)
	quit(0 if errors.is_empty() else 1)
