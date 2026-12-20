extends SceneTree

func _initialize()->void:
	call_deferred("run")

func key(c:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=c
	e.pressed=true
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func left_click(p:Vector2)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=root.get_final_transform()*p
	e.pressed=true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	give_release(e)

func give_release(original:InputEventMouseButton)->void:
	var e:=original.duplicate() as InputEventMouseButton
	e.pressed=false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	g.wave_mode=true
	g.district=1
	root.add_child(g)
	g.intro_playing=false
	g.set_process(false)
	for a in g.wave_actors:
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	var box:Node3D=g.mystery_box
	var probe:=RandomNumberGenerator.new()
	var epic:=-1
	for i in 1200:
		probe.seed=i
		if probe.randi_range(1,10000)>9850:
			epic=i
			break
	assert(epic>=0)
	assert(box.KEYS[box.tier_index(9850)]=="heavy_rifle" and box.KEYS[box.tier_index(9851)]=="ray_pistol")
	assert(g.special_capacity("sniper")==5 and g.special_capacity("ray_pistol")==8)
	assert(not g.buy_upgrade("ray_pistol"))
	g.player.position=Vector3(-2.3,0,16.6)
	g.money=80
	box.roll_rng.seed=epic
	key(KEY_E)
	assert(g.money==50 and box.state==&"rolling" and box.rarity=="Epic")
	key(KEY_E)
	assert(not g.upgrades.has("ray_pistol") and box.claim_count==0)
	box._process(4.5)
	assert(box.state==&"reveal" and box.previews[4].visible)
	assert(box.previews[4].find_children("*","MeshInstance3D",true,false).size()>3)
	key(KEY_E)
	key(KEY_E)
	assert(box.claim_count==1 and g.money==50 and g.special_weapon=="ray_pistol")
	assert(g.special_ammo["ray_pistol"]==8 and g.active_weapon_rarity()=="Epic")
	assert(g.prism_sound.stream!=g.rifle_sound.stream)
	var mount:Node3D=g.special_meshes["ray_pistol"]
	assert(mount.visible and mount.get_parent().name==&"Visual_Hand_R")
	g.player.position=Vector3(0,0,24)
	g.yaw=0.0
	g.pitch=0.0
	g.move_camera()
	var target:Vector3=g.camera.project_ray_origin(root.get_visible_rect().size*0.5)+g.camera.project_ray_normal(root.get_visible_rect().size*0.5)*7.5
	g.spawn_wave_actor("walker",Vector3(target.x,0,target.z),0)
	var zombie:Node3D=g.wave_actors.back()
	g.ZombieGroundEntry.step(zombie,1.0)
	left_click(root.get_visible_rect().size*0.5)
	assert(g.special_ammo["ray_pistol"]==7 and g.hero_shot_recoil.weight()>0.0)
	assert(g.shots_in_flight.back().mode=="ray_pistol" and g.shots_in_flight.back().node.name==&"PrismPulse")
	for _i in 30:
		g.advance_shots(1.0/60)
	assert(not g.wave_actors.has(zombie) and g.money==60)
	assert(g.refill_owned_ammo() and g.special_ammo["ray_pistol"]==8)
	# Aim through a real D1 storefront wall: visual reach cannot start the
	# projectile on the far side, and the target behind it stays untouched.
	g.player.position=Vector3(2.0,0,9.51)
	g.yaw=0.0
	g.pitch=0.0
	g.move_camera()
	g.fire_cd=0.0
	g.spawn_wave_actor("walker",Vector3(2.5,0,7.25),0)
	var sheltered:Node3D=g.wave_actors.back()
	g.ZombieGroundEntry.step(sheltered,1.0)
	var before_hp:int=sheltered.get_meta("hp")
	left_click(root.get_visible_rect().size*0.5)
	assert(g.shots_in_flight.back().node.position.z>=9.155)
	for _j in 30:
		g.advance_shots(1.0/60)
	assert(g.wave_actors.has(sheltered) and sheltered.get_meta("hp")==before_hp and g.money==60)

	print("PRISM EPIC PASS: seeded Epic, distinct weapon, native fire, damage and Max Ammo; no duplicate debit")
	quit()
