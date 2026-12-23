extends SceneTree
func _initialize()->void:
	call_deferred("run")

func ride(lift)->bool:
	if not lift.request() or lift.request(): return false
	for i in 400:
		await process_frame
		if not lift.riding: return true
	return false

func wave_state(g)->Array:
	var actors:Array=[]
	for actor in g.wave_actors:
		actors.append([actor.get_instance_id(), int(actor.get_meta("hp"))])
	return [actors,g.wave_queue.duplicate(),g.horde_spawned,g.wave]

func street_positions(g)->Array:
	var positions:Array=[]
	for actor in g.wave_actors: positions.append(actor.position)
	return positions

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	var lift=g.get("tower_lift")
	if not is_instance_valid(lift):
		print("FAIL no tower lift")
		quit(1)
		return
	var player=g.player
	var hud=g.night_hud
	g.health=76
	g.money=89
	g.pistol_ammo=7
	g.grenades=1
	var ids=[g.health,g.money,g.pistol_ammo,g.wave,g.grenades]
	# Require a live round with real queued reinforcements (not two equal empty arrays).
	var wounded:=false
	for i in 240:
		for actor in g.wave_actors:
			var hp:int=actor.get_meta("hp")
			if hp>1 and not actor.has_meta(&"d1_ground_elapsed"):
				g.hit_wave_enemy(actor,actor.position+Vector3.UP,1)
				wounded=int(actor.get_meta("hp"))==hp-1
				if wounded:break
		if wounded:break
		await process_frame
	if not wounded or g.wave_queue.is_empty():
		print("FAIL setup: missing wounded street actor or pending reinforcement")
		quit(1)
		return
	# Freeze only the test's spawn clock and movement; actual room combat is
	# verified by separate live contact, shot and wave-clear regressions.
	g.horde_delay=999.
	for actor in g.wave_actors:actor.set_meta("speed",0.)
	var baseline:=wave_state(g)
	var blocked:bool=not lift.request()
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(lift)
	up=up and lift.upstairs and g.player.position.distance_to(Vector3(57.2,0,84))<1.0
	var upper:bool=wave_state(g)==baseline and g.tower_landing.is_visible_in_tree()
	for actor in g.wave_actors:
		upper=upper and bool(actor.get_meta(&"tower_arcade_actor",false)) and g.tower_actor_active(actor) and g.tower_floor_id()==2
		actor.set_meta("swing",999.)
	var original:Vector3=g.player.position
	var local:Vector3=Basis(Vector3.UP,-g.yaw)*Vector3.RIGHT
	g.stick=Vector2(local.x,local.z)
	for i in 30:await process_frame
	g.stick=Vector2.ZERO
	var walked:bool=g.player.position.x>original.x+.2
	var far:Vector3=g.constrain_move(g.player.position,g.player.position+Vector3.RIGHT*100.)
	var bounded:bool=far.x<=70.051 and far.x>54. # expanded room; exact east-wall gate covered by expansion smoke
	for i in 100:
		var diff:Vector3=original-g.player.position
		if diff.length()<.16:break
		local=Basis(Vector3.UP,-g.yaw)*diff.normalized()
		g.stick=Vector2(local.x,local.z)
		await process_frame
	g.stick=Vector2.ZERO
	var back:bool=await ride(lift)
	back=back and not lift.upstairs and g.player.position.distance_to(Vector3(14.5,0,84))<1.
	var intact:bool=g==current_scene and player==g.player and hud==g.night_hud and wave_state(g)==baseline and ids==[g.health,g.money,g.pistol_ammo,g.wave,g.grenades]
	var again:bool=await ride(lift)
	again=again and lift.upstairs and not lift.curtain.visible and wave_state(g)==baseline
	var at:Vector3=player.position
	lift._arrive(2,1,lift.trip-1)
	var stale:bool=lift.upstairs and player.position==at
	var last:bool=await ride(lift)
	last=last and not lift.upstairs and wave_state(g)==baseline
	for actor in g.wave_actors:last=last and not bool(actor.get_meta(&"tower_arcade_actor",false)) and g.tower_actor_active(actor) and g.tower_floor_id()==1
	print("LIFT range=",blocked," up=",up," local=",upper," moved=",walked," bounded=",bounded," return=",back," state=",intact," repeat=",again and last," stale=",stale)
	quit(0 if blocked and up and upper and walked and bounded and back and intact and again and stale and last else 1)
