extends SceneTree
func _initialize()->void:
	call_deferred("run")

func ride(lift)->bool:
	if not lift.request() or lift.request(): return false
	for i in 400:
		await process_frame
		if not lift.riding: return true
	return false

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
	var wave_actor_ids:Array=[]
	for actor in g.wave_actors: wave_actor_ids.append(actor.get_instance_id())
	var pending_count:int=g.wave_queue.size()
	var blocked:bool=not lift.request()
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(lift)
	up=up and lift.upstairs and g.player.position.distance_to(Vector3(57.2,0,84))<1.0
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
	var after_actor_ids:Array=[]
	for actor in g.wave_actors: after_actor_ids.append(actor.get_instance_id())
	safe=safe and wave_actor_ids==after_actor_ids and pending_count==g.wave_queue.size()
	print("LIFT range=",blocked," up=",up," walked=",walked," bounded=",bounded," return=",back," state=",intact," safe_noncombat=",safe)
	quit(0 if blocked and up and walked and bounded and back and intact and safe and landing_visible else 1)
