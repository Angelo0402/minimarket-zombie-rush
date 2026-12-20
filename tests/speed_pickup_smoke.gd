extends SceneTree

func _initialize()->void:
	call_deferred("run")

func kill_walker(g:Node3D,at:Vector3) -> void:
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
	var probe:=RandomNumberGenerator.new()
	var win:=-1
	var lose:=-1
	for seed_candidate in range(200):
		probe.seed=seed_candidate
		if probe.randi_range(1,1000)<=g.SPEED_DROP_PER_1000:
			win=seed_candidate
		else:
			lose=seed_candidate
	assert(win>=0 and lose>=0)
	var at:=Vector3(0,0,24.2)
	g.speed_drop_rng.seed=lose
	kill_walker(g,at)
	assert(not is_instance_valid(g.speed_pickup) and g.money==10)
	g.wave=2
	g.speed_drop_rng.seed=win
	kill_walker(g,at)
	assert(is_instance_valid(g.speed_pickup) and g.money==20)
	var shoes:Node3D=g.speed_pickup
	assert(shoes.name==&"SpeedShoes" and shoes.find_children("*","Label3D",true,false).is_empty())
	assert(is_equal_approx(float(shoes.get_meta(&"speed_expires_at"))-g.tick,30.0))
	assert(is_instance_valid(g.speed_pickup_sound) and g.speed_pickup_sound.stream!=g.coin_sound.stream)
	g.player.position=Vector3(shoes.position.x,0,shoes.position.z)
	g.update_speed_boost(0,true)
	assert(g.speed_pickup==null and g.speed_boost_left==30.0 and is_equal_approx(g.movement_speed(),5.25))
	assert(is_equal_approx(g.movement_speed(1.0),5.25) and g.mobile_combat_hud.speed_icon_alpha==1.0)
	g.update_speed_boost(20.8,false)
	assert(is_equal_approx(g.speed_boost_left,9.2) and g.mobile_combat_hud.speed_icon_alpha<0.2)
	g.speed_drop_rng.seed=win
	kill_walker(g,at)
	shoes=g.speed_pickup
	g.player.position=Vector3(shoes.position.x,0,shoes.position.z)
	g.update_speed_boost(0,true)
	assert(g.speed_boost_left==30.0)
	g.speed_drop_rng.seed=win
	kill_walker(g,at)
	var end:float=g.speed_pickup.get_meta(&"speed_expires_at")
	g.player.position=Vector3(0,0,16.0)
	g.tick=end-0.01
	g.update_speed_boost(29.99,false)
	assert(is_instance_valid(g.speed_pickup) and g.speed_boost_left>0.0)
	g.tick=end
	g.update_speed_boost(0.02,false)
	assert(g.speed_pickup==null and g.speed_boost_left==0.0 and is_equal_approx(g.movement_speed(),3.75))
	assert(g.mobile_combat_hud.speed_icon_alpha==0.0)
	print("SPEED SHOES PASS: random only, 30s life/buff, refresh not stack, no label, HUD blink, separate audio")
	quit()
