extends SceneTree

func _initialize()->void:
	call_deferred("run")

func kill_walker(g:Node3D,at:Vector3)->void:
	g.spawn_wave_actor("walker",at,0)
	var actor:Node3D=g.wave_actors.back()
	g.ZombieGroundEntry.step(actor,1.0)
	g.hit_wave_enemy(actor,actor.position+Vector3.UP,99,Vector3.ZERO,"pistol")

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	g.wave_mode=true
	g.district=1
	root.add_child(g)
	g.intro_playing=false
	g.set_process(false)
	g.wave_queue.clear()
	for actor in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	var rng:=RandomNumberGenerator.new()
	var win:=-1
	var miss:=-1
	for i in range(150):
		rng.seed=i
		if rng.randi_range(1,1000)<=g.ARMOR_PLATE_DROP_PER_1000:
			win=i
		else:
			miss=i
	assert(win>=0 and miss>=0)
	var site:=Vector3(0,0,23.7)
	g.armor_plate_drop_rng.seed=win
	kill_walker(g,site)
	assert(g.armor_plate_pickup==null and g.money==10)
	g.wave=5
	g.wave_delay=30.0
	g.money=90
	g.player.position=Vector3(-10,0,11.8)
	g.upgrade_kiosk.open_shop()
	assert(g.upgrade_kiosk.choose("armor") and g.armor_purchased and g.armor==40)
	g.upgrade_kiosk.close_shop()
	g.wave=6
	g.armor_plate_drop_rng.seed=miss
	kill_walker(g,site)
	assert(g.armor_plate_pickup==null)
	g.armor_plate_drop_rng.seed=win
	kill_walker(g,site)
	var plate:Node3D=g.armor_plate_pickup
	assert(plate.name==&"ArmorPlate" and plate.has_node("CeramicPlate") and plate.find_children("*","Label3D",true,false).is_empty())
	assert(is_equal_approx(float(plate.get_meta(&"plate_expires_at"))-g.tick,30.0))
	g.player.position=Vector3(plate.position.x,0.0,plate.position.z)
	g.update_armor_plate(0,true)
	assert(g.armor_plate_pickup==plate and g.armor==40)
	g.hurt_player(18)
	var hp:int=g.health
	var cash:int=g.money
	var ammo:int=g.pistol_ammo
	# A thin physical facade between two otherwise close points still blocks.
	plate.position=Vector3(2.5,0.32,9.36)
	g.player.position=Vector3(2.5,0,8.68)
	g.update_armor_plate(0,true)
	assert(g.armor_plate_pickup==plate and g.armor==22)
	g.player.position=Vector3(2.5,0,9.80)
	g.update_armor_plate(0,true)
	assert(g.armor_plate_pickup==null and g.armor==37 and g.health==hp and g.money==cash and g.pistol_ammo==ammo)
	g.armor_plate_drop_rng.seed=win
	kill_walker(g,site)
	plate=g.armor_plate_pickup
	assert(g.armor_plates_generated_this_wave==2 and is_instance_valid(plate))
	g.player.position=Vector3(plate.position.x,0,plate.position.z)
	g.update_armor_plate(0,true)
	assert(g.armor==40)
	kill_walker(g,site)
	assert(g.armor_plate_pickup==null and g.armor_plates_generated_this_wave==2)
	g.wave=7
	g.armor_plate_drop_rng.seed=win
	kill_walker(g,site)
	plate=g.armor_plate_pickup
	g.tick=float(plate.get_meta(&"plate_expires_at"))
	g.update_armor_plate(0,true)
	assert(g.armor_plate_pickup==null)
	print("ARMOR PLATE PASS: entitlement, rare, two per wave, full blocked, LOS, +15 capped, 30s expiry")
	quit()
