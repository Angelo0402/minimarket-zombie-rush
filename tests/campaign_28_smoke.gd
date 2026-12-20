extends SceneTree

func _initialize()->void:
	call_deferred("run")

func wait_level(number:int)->Node:
	# Yield a timer occasionally so worker-thread scene loads can progress on
	# fast headless runs instead of racing through a pure frame budget.
	for i in range(3000):
		if is_instance_valid(current_scene) and current_scene.get("district")==number:
			var level:Node=current_scene
			level.set_process(false)
			return level
		await process_frame
		if i%90==89:
			await create_timer(0.01).timeout
	return null

func exhausted(g:Node,totals:Array[int])->bool:
	for n in range(1,4):
		var before:int=g.enemies_downed
		for packet in range(32):
			if g.wave_actors.size()>g.HORDE_CAP:
				return false
			for actor in g.wave_actors.duplicate():
				g.hit_wave_enemy(actor,actor.position+Vector3.UP,99)
			if g.wave_queue.is_empty():
				break
			if g.wave_cleared or g.wave_delay>=0.0:
				return false
			g.update_horde(2.9)
		if g.enemies_downed-before!=totals[n-1]:
			return false
		if n<3:
			if g.wave_delay<=0:
				return false
			g.process_wave(2.4)
			if g.wave!=n+1:
				return false
	return g.wave_cleared

func walk_into_gate(g:Node)->bool:
	g.set_camera_mode(true)
	var start:Vector2=root.get_visible_rect().size*Vector2(0.27,0.53)
	var held:=InputEventScreenTouch.new()
	held.index=28
	held.pressed=true
	held.position=start
	root.push_input(held,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=28
	for i in range(380):
		if g.changing_map:
			return true
		var offset:Vector3=g.exit_position()-g.player.position
		var delta:=Vector2(offset.x,offset.z).normalized()*90.0
		drag.position=start+delta
		drag.relative=delta
		root.push_input(drag,true)
		g._process(1.0/60.0)
	return g.changing_map

func fight_opening(g:Node)->bool:
	g.set_camera_mode(true)
	g.equip(false)
	var actor:Node3D=g.wave_actors[0]
	var offset:Vector3=actor.position-g.player.position
	var length:=Vector2(offset.x,offset.z).length()
	g.yaw=atan2(-offset.x,-offset.z)+asin(clampf(0.43/length,-0.99,0.99))
	g.move_camera()
	var hp:int=actor.get_meta("hp")
	var rounds:int=g.pistol_ammo
	g.fire_cd=0.0
	g.fire()
	g.advance_shots(0.8)
	var top:bool=g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and g.pistol_ammo==rounds-1 and int(actor.get_meta("hp"))<hp
	g.set_camera_mode(false)
	return top and g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE

func transition(g:Node,new_district:int,new_title:String,walk:bool)->Node:
	if not is_instance_valid(g) or not is_instance_valid(g.gate) or not g.gate_message.text.begins_with(new_title):
		return null
	if walk:
		if not walk_into_gate(g):
			return null
	else:
		g.player.position=g.exit_position()
		g.process_wave(0.017)
	if not g.changing_map or not is_instance_valid(g.stage_loader) or not g.stage_loader.visible:
		return null
	return await wait_level(new_district)

func stop(label:String)->void:
	print("CAMPAIGN FAILURE: ",label)
	quit(1)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await process_frame
	await process_frame
	var title:Node=current_scene
	if not is_instance_valid(title) or title.play.text!="PLAY":
		stop("title")
		return
	title.play.pressed.emit()
	var street:Node=await wait_level(1)
	if not is_instance_valid(street):
		stop("start")
		return
	var intro:bool=street.intro_playing and is_instance_valid(street.opening)
	street.opening.set_process(false)
	for j in range(202):
		if is_instance_valid(street.opening) and street.intro_playing:
			street.opening._process(1.0/60.0)
	if not intro or street.intro_playing or not exhausted(street,[4,6,8]):
		stop("intro or street")
		return
	var service:Node=await transition(street,2,"SERVICE YARD",false)
	if not is_instance_valid(service) or not exhausted(service,[5,7,9]):
		stop("service")
		return
	var frozen:Node=await transition(service,3,"FROZEN DEPOT",false)
	if not is_instance_valid(frozen) or not exhausted(frozen,[6,8,10]):
		stop("frozen")
		return
	var boiler:Node=await transition(frozen,4,"BOILER TUNNELS",false)
	if not is_instance_valid(boiler) or not exhausted(boiler,[7,9,11]):
		stop("boiler")
		return
	boiler.health=66
	boiler.money=123
	boiler.grenades=1
	boiler.upgrades["minigun"]=true
	boiler.special_ammo["minigun"]=14
	boiler.rifle_ammo=19
	boiler.pistol_ammo=10
	boiler.weapon_collected=true
	boiler.chest_rewards["pistol"]="Rare"
	boiler.equip_special("minigun")
	var freight:Node=await transition(boiler,5,"FREIGHT YARD",true)
	if not is_instance_valid(freight):
		stop("freight gate movement")
		return
	var snapshot:Dictionary=get_meta("run_checkpoint",{})
	var stored:bool=freight.health==66 and freight.money==123 and freight.grenades==1 and freight.special_weapon=="minigun" and freight.rifle_ammo==19 and freight.special_ammo["minigun"]==14 and freight.pistol_ammo==10 and snapshot.district==5 and freight.player_dash.active_left<=0 and freight.player_dash.cooldown_left<=0 and is_instance_valid(freight.chest)
	if not stored:
		stop("freight live loadout")
		return
	freight.money=999
	freight.health=11
	freight.restart_run()
	for j in range(4):
		await process_frame
	freight=await wait_level(5)
	if not is_instance_valid(freight) or freight.money!=123 or freight.health!=100 or freight.special_ammo["minigun"]!=14 or freight.special_weapon!="minigun":
		stop("freight checkpoint")
		return
	if not fight_opening(freight) or not exhausted(freight,[6,9,10]):
		stop("freight shot/waves")
		return
	freight.health=61
	freight.equip_special("minigun")
	var arcade:Node=await transition(freight,6,"NEON ARCADE",true)
	if not is_instance_valid(arcade):
		stop("arcade gate movement")
		return
	var arrived:Dictionary=get_meta("run_checkpoint",{})
	if not (arcade.health==61 and arcade.money>=123 and arcade.special_weapon=="minigun" and arcade.special_ammo["minigun"]==14 and arrived.district==6 and is_instance_valid(arcade.chest)):
		stop("arcade loadout/checkpoint")
		return
	if not fight_opening(arcade) or not exhausted(arcade,[6,9,10]):
		stop("arcade shot/waves")
		return
	var complete:bool=await verify_tail(arcade)
	print("CAMPAIGN title+intro=true first_five_portals=true live_loadout=true checkpoint_restore=true new_shots+cameras=true quotas=18/21/24/27/25/25 tail=",complete)
	quit(0 if complete else 1)

func verify_tail(arcade:Node)->bool:
	# v28's former endpoint is a real gate in the extended campaign.
	return arcade.banner.text=="DISTRICT CLEARED" and arcade.has_next_district() and is_instance_valid(arcade.gate) and arcade.gate_message.text.begins_with("METRO STATION")
