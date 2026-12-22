extends SceneTree
const Arsenal=preload("res://arsenal_weapons.gd")
const IDS: Array[String]=["smg","burst_rifle","heavy_rifle","sniper"]

func _initialize()->void:
	call_deferred("run")

func finger(i:int,at:Vector2,pressed:bool,canceled:=false)->void:
	var touch:=InputEventScreenTouch.new()
	touch.index=i
	touch.position=at
	touch.pressed=pressed
	touch.canceled=canceled
	root.push_input(touch,true)

func drag(i:int,at:Vector2)->void:
	var event:=InputEventScreenDrag.new()
	event.index=i
	event.position=at
	root.push_input(event,true)

func clear_shots(g:Node)->void:
	for shot in g.shots_in_flight:
		shot.node.queue_free()
	g.shots_in_flight.clear()

func equip_test(g:Node,kind:String)->void:
	g.reset_controls()
	clear_shots(g)
	g.equip_special(kind)
	g.fire_cd=0.0

func wait_district(district:int)->Node:
	for i in range(3000):
		if is_instance_valid(current_scene) and current_scene.get("district")==district:
			var level:Node=current_scene
			level.set_process(false)
			return level
		await process_frame
		if i%100==99:
			await create_timer(0.01).timeout
	return null

func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	await process_frame
	var results:Dictionary={}
	g.player.position=Vector3(-10,0,11.8)
	var market:Node=g.upgrade_kiosk
	market.open_shop()
	results["new_shop_affordability"]=market.opened and paused and not g.buy_upgrade("sniper") and not g.upgrades.has("sniper")
	g.money=160
	var purchases:=true
	for kind in IDS:
		var profile:=Arsenal.profile(kind)
		var previous:int=g.money
		market.update_cards()
		market.cards[kind].pressed.emit()
		purchases=purchases and g.money==previous-int(profile.price) and g.special_weapon==kind and g.special_ammo[kind]==profile.capacity and g.mobile_combat_hud.weapon==profile.title
		market.cards[kind].pressed.emit()
		purchases=purchases and g.money==previous-int(profile.price)
	market.close_shop()
	results["four_real_shop_cards"]=purchases and not paused
	results["cycle"]=g.special_weapon=="sniper"
	g.cycle_weapon()
	results["cycle"]=results["cycle"] and g.special_weapon.is_empty()
	g.cycle_weapon()
	results["cycle"]=results["cycle"] and g.special_weapon=="smg"
	var mounts:=true
	for kind in IDS:
		mounts=mounts and g.special_meshes[kind].get_parent() is BoneAttachment3D and g.special_meshes[kind].find_children("*","MeshInstance3D",true,false).size()>=1
	results["held_four"]=mounts
	g.set_camera_mode(true)
	g.player.position=Vector3(0,0,20)
	g.yaw=0.0
	g.move_camera()
	for actor in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.spawn_wave_actor("walker",Vector3(0.43,0,15.0),0)
	var enemy:Node3D=g.wave_actors[0]
	enemy.set_meta("speed",0.0)
	var fire_button:Vector2=g.fire_button_center()
	for kind in IDS:
		equip_test(g,kind)
		enemy.set_meta("hp",50)
		var old:int=g.special_ammo[kind]
		finger(20,fire_button,true)
		finger(20,fire_button,false)
		var projectile:Dictionary=g.shots_in_flight.back()
		var interval:float=g.fire_cd
		g.advance_shots(0.75)
		results[kind+"_real_impact"]=g.special_ammo[kind]==old-1 and int(enemy.get_meta("hp"))==50-int(Arsenal.profile(kind).damage) and projectile.mode==kind and is_equal_approx(interval,Arsenal.profile(kind).interval)
	# Short-range SMG expires before a target that the sniper reaches.
	enemy.position=Vector3(0.43,0,10)
	enemy.set_meta("hp",50)
	equip_test(g,"smg")
	g.fire()
	g.advance_shots(0.75)
	var smg_short:bool=enemy.get_meta("hp")==50 and g.shots_in_flight.is_empty()
	equip_test(g,"sniper")
	g.fire()
	g.advance_shots(0.75)
	results["range_distinct"]=smg_short and enemy.get_meta("hp")==45
	# Close-to-wall case: sniper art extends past facade, but no projectile
	# from any new weapon may begin on the far side of that wall.
	g.player.position=Vector3(2.9,0,g.DOOR_Z+0.82)
	enemy.position=Vector3(3.33,0,g.DOOR_Z-1.8)
	enemy.set_meta("hp",50)
	g.move_camera()
	var no_penetration:=true
	for kind in IDS:
		equip_test(g,kind)
		g.fire()
		var projectile:Dictionary=g.shots_in_flight.back()
		no_penetration=no_penetration and projectile.node.position.z>g.DOOR_Z+0.125
		g.advance_shots(0.75)
		no_penetration=no_penetration and enemy.get_meta("hp")==50 and g.shots_in_flight.is_empty()
	results["wall_blocks_all"]=no_penetration
	g.player.position=Vector3(0,0,20)
	enemy.position=Vector3(0.43,0,15)
	enemy.set_meta("hp",50)
	g.move_camera()
	equip_test(g,"burst_rifle")
	g.special_ammo["burst_rifle"]=12
	g.sync_weapon()
	finger(20,fire_button,true)
	finger(20,fire_button,false)
	var opening:bool=g.special_ammo.burst_rifle==11 and g.burst_left==2
	g._process(0.044)
	var not_early:bool=g.special_ammo.burst_rifle==11
	g._process(0.045)
	var second:bool=g.special_ammo.burst_rifle==10 and g.burst_left==1
	g._process(0.089)
	var third:bool=g.special_ammo.burst_rifle==9 and g.burst_left==0
	g._process(0.35)
	results["burst_three_timed"]=opening and not_early and second and third and enemy.get_meta("hp")==47
	# Aim ring can fire a semiautomatic burst once per deliberate re-engage
	# and does not steal the movement or Dash fingers.
	equip_test(g,"burst_rifle")
	enemy.set_meta("hp",50)
	var right:=root.get_visible_rect().size*Vector2(0.68,0.45)
	var left:=root.get_visible_rect().size*Vector2(0.27,0.52)
	var dash_at:Vector2=g.player_dash.button.get_global_rect().get_center()
	var old:int=g.special_ammo.burst_rifle
	finger(8,left,true)
	drag(8,left+Vector2(83,0))
	finger(9,right,true)
	drag(9,right+Vector2(0,-76))
	g._process(0.01)
	finger(12,dash_at,true)
	g._process(0.09)
	g._process(0.09)
	g._process(0.60)
	results["topdown_ring_dash_no_repeat"]=g.touch_id==8 and g.look_id==9 and g.player_dash.cooldown_left>0.0 and g.special_ammo.burst_rifle==old-3 and g.burst_left==0 and g.top_controls.engaged
	g.reset_controls()
	for reason in ["pause","equip","camera","focus_cancel"]:
		equip_test(g,"burst_rifle")
		g.special_ammo.burst_rifle=7
		g.sync_weapon()
		finger(20,fire_button,true)
		var started:bool=g.burst_left==2
		match reason:
			"pause":
				g.pause_panel.toggle_pause()
				g.pause_panel.toggle_pause()
			"equip":
				g.equip_special("sniper")
			"camera":
				g.set_camera_mode(not g.top_down)
			"focus_cancel":
				finger(20,fire_button,false,true)
		finger(20,fire_button,false)
		g._process(0.25)
		results["cancel_"+reason]=started and g.special_ammo.burst_rifle==6 and g.burst_left==0
	for kind in IDS:
		equip_test(g,kind)
		g.special_ammo[kind]=1
		g.sync_weapon()
		var pistol:int=g.pistol_ammo
		g.fire()
		results[kind+"_fallback"]=g.special_weapon.is_empty() and g.special_ammo[kind]==0 and g.burst_left==0 and g.ammo==pistol
	var refilled:bool=g.refill_owned_ammo()
	for kind in IDS:
		refilled=refilled and g.special_ammo[kind]==Arsenal.profile(kind).capacity
	results["max_ammo_owned_only"]=refilled and not g.special_ammo.has("minigun") and not g.special_ammo.has("flame")
	equip_test(g,"burst_rifle")
	g.fire()
	g.load_next_district()
	var next:Node=await wait_district(2)
	var persisted:bool=is_instance_valid(next)
	if persisted:
		persisted=next.burst_left==0 and next.special_weapon=="burst_rifle" and next.special_ammo.burst_rifle==11 and next.special_ammo.sniper==5 and next.special_ammo.smg==20 and next.special_ammo.heavy_rifle==7
		next.special_ammo.burst_rifle=1
		next.money=999
		next.restart_run()
		for j in range(4):
			await process_frame
		next=await wait_district(2)
		persisted=persisted and is_instance_valid(next) and next.burst_left==0 and next.special_weapon=="burst_rifle" and next.special_ammo.burst_rifle==11 and next.money==0
	results["transition_restart_owned_modes"]=persisted
	print("ARSENAL V30 ",results)
	quit(1 if results.values().has(false) else 0)
