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
	for i in 240:
		if not g.wave_actors.is_empty() and not g.wave_queue.is_empty(): break
		await process_frame
	var wounded:=false
	for actor in g.wave_actors:
		var hp:int=actor.get_meta("hp")
		if hp>1 and not actor.has_meta(&"d1_ground_elapsed"):
			g.hit_wave_enemy(actor,actor.position+Vector3.UP,1)
			wounded=int(actor.get_meta("hp"))==hp-1
			if wounded: break
	if not wounded or g.wave_queue.is_empty():
		print("FAIL setup: missing wounded street actor or pending reinforcement")
		quit(1)
		return
	var baseline:=wave_state(g)
	var blocked:bool=not lift.request()
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(lift)
	up=up and lift.upstairs and g.player.position.distance_to(Vector3(57.2,0,84))<1.0
	var upper_arrival_state:bool=wave_state(g)==baseline
	var landing_visible:bool=g.tower_landing.is_visible_in_tree()
	g.fire_cd=0.0
	g.fire()
	g.throw_grenade()
	var safe:bool=g.pistol_ammo==7 and g.grenades==1
	var start:Vector3=g.player.position
	var local:Vector3=Basis(Vector3.UP,-g.yaw)*Vector3.RIGHT
	g.stick=Vector2(local.x,local.z)
	for i in 36: await process_frame
	g.stick=Vector2.ZERO
	var walked:bool=g.player.position.x>start.x+.2
	var far:Vector3=g.constrain_move(g.player.position,g.player.position+Vector3.RIGHT*100.0)
	var bounded:bool=far.x<65.0 and far.x>54.0
	for i in 100:
		var diff:Vector3=start-g.player.position
		if diff.length()<.16: break
		local=Basis(Vector3.UP,-g.yaw)*diff.normalized()
		g.stick=Vector2(local.x,local.z)
		await process_frame
	g.stick=Vector2.ZERO
	var back:bool=await ride(lift)
	back=back and not lift.upstairs and g.player.position.distance_to(Vector3(14.5,0,84))<1.0
	var intact:bool=g==current_scene and player==g.player and hud==g.night_hud and ids==[g.health,g.money,g.pistol_ammo,g.wave,g.grenades] and not g.tower_landing.is_visible_in_tree() and g.ui.find_children("NightDistrictHUD","Control",true,false).size()==1
	safe=safe and upper_arrival_state and wave_state(g)==baseline
	var up_again:bool=await ride(lift)
	up_again=up_again and lift.upstairs and lift.curtain.visible==false and wave_state(g)==baseline
	var second_pos:Vector3=player.position
	# A stale arrival callback must not pull an idle rider back downstairs.
	lift._arrive(false)
	var stale_ignored:bool=lift.upstairs and player.position==second_pos
	var frozen:=street_positions(g)
	var spawn_clock:float=g.horde_delay
	g.special_ammo["flame"]=5
	g.flame_fuel_clock=0.0
	g.fire_cd=0.0
	g.fire()
	g.throw_grenade()
	g.stream_flamethrower(.2)
	for i in 180: await process_frame
	safe=safe and street_positions(g)==frozen and wave_state(g)==baseline and is_equal_approx(g.horde_delay,spawn_clock)
	safe=safe and g.pistol_ammo==7 and g.grenades==1 and int(g.special_ammo.get("flame",0))==5
	var back_again:bool=await ride(lift)
	back_again=back_again and not lift.upstairs and player.position.distance_to(Vector3(14.5,0,84))<1.0
	intact=intact and wave_state(g)==baseline and g==current_scene and player==g.player and hud==g.night_hud and ids==[g.health,g.money,g.pistol_ammo,g.wave,g.grenades]
	print("LIFT range=",blocked," up=",up," walked=",walked," bounded=",bounded," return=",back," second=",up_again and back_again," stale_ignored=",stale_ignored," wounded=",wounded," pending=",baseline[1]," state=",intact," safe_noncombat=",safe)
	quit(0 if blocked and up and walked and bounded and back and up_again and back_again and stale_ignored and intact and safe and landing_visible else 1)
