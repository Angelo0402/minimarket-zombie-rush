extends SceneTree

func _initialize()->void:
	run.call_deferred()

func touch(p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=3
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func pad_y(down:bool,device:=3)->void:
	var e:=InputEventJoypadButton.new()
	e.device=device
	e.button_index=JOY_BUTTON_Y
	e.pressed=down
	root.push_input(e,true)

func check_controller(g,b)->bool:
	var box_pose:Vector3=g.player.position
	# This input/economy fixture stays beside the box for two full spins in a live wave.
	g.health=10000
	# Previous touch test opened roll 2. Start from its real reveal.
	for i in 280: await physics_frame
	var ok:bool=b.state==&"reveal" and b.button.visible
	g.player.position=Vector3(0,0,15)
	for i in 2: await physics_frame
	pad_y(true);pad_y(false)
	ok=ok and b.claim_count==1 and b.roll_count==2 and g.money==30
	g.player.position=box_pose
	for i in 2: await physics_frame
	pad_y(true)
	ok=ok and b.claim_count==2 and b.roll_count==2 and g.money==30
	# A held/replayed press after closing must not buy another roll.
	for i in 30: await physics_frame
	pad_y(true)
	ok=ok and b.state==&"closed" and b.roll_count==2 and g.money==30
	pad_y(false);pad_y(true)
	ok=ok and b.state==&"rolling" and b.roll_count==3 and g.money==0
	for i in 280: await physics_frame
	pad_y(true)
	ok=ok and b.state==&"reveal" and b.claim_count==2
	# Losing an unrelated controller must not drop ownership; the actual owner
	# may disappear without a release, and a replacement must then be able to claim.
	Input.joy_connection_changed.emit(4,false)
	pad_y(true,4);pad_y(false,4)
	ok=ok and b.state==&"reveal" and b.claim_count==2
	Input.joy_connection_changed.emit(3,false)
	pad_y(true,4);pad_y(false,4)
	ok=ok and b.claim_count==3 and b.roll_count==3 and g.money==0
	var rack=g.shop_interactions
	g.player.position=Vector3(3.25,0,8.48)
	g.yaw=-0.18
	for i in 90: await physics_frame
	rack.update_prompt()
	var before:bool=bool(g.player.get_meta("shop_reference_sunglasses",false))
	pad_y(true);pad_y(false)
	var rack_ok:bool=rack.shown and bool(g.player.get_meta("shop_reference_sunglasses",false))!=before and b.roll_count==3 and b.claim_count==3
	print("BOX_PAD outside shop context=",rack_ok," shown=",rack.shown)
	ok=ok and rack_ok
	print("BOX_PAD rolls=",b.roll_count," claims=",b.claim_count," cash=",g.money," pass=",ok)
	return ok

func run()->void:
	create_timer(25).timeout.connect(func():quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing or not is_instance_valid(g.player): await physics_frame
	var b=g.find_child("MysteryBox",true,false)
	if b==null: push_error("Missing live MysteryBox");quit(1);return
	var ok:=true
	var counts:=[0,0,0,0,0]
	for n in range(1,10001): counts[b.tier_index(n)]+=1
	ok=ok and counts==[4500,3000,1700,650,150]
	for dir in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
		g.player.position=b.global_position+dir*1.45
		if b.near(): break
	for i in 3: await physics_frame
	ok=ok and b.near() and b.button.visible
	var pos:Vector2=b.button.get_global_rect().get_center()
	g.money=0
	touch(pos,true);touch(pos,false)
	ok=ok and b.roll_count==0 and g.money==0
	g.money=90
	# Force the rarest valid ticket while retaining the actual purchase path.
	var rng:=RandomNumberGenerator.new()
	for seed_value in 10000:
		rng.seed=seed_value
		if b.tier_index(rng.randi_range(1,10000))==4:
			b.roll_rng.seed=seed_value
			break
	touch(pos,true);touch(pos,false)
	ok=ok and b.roll_count==1 and g.money==60
	for i in 245: await physics_frame
	ok=ok and b.state==&"rolling" and b.claim_count==0
	for i in 35: await physics_frame
	ok=ok and b.state==&"reveal" and b.button.visible
	touch(pos,true);touch(pos,false);touch(pos,false)
	for down in [true,false]:
		var m:=InputEventMouseButton.new()
		m.device=InputEvent.DEVICE_ID_EMULATION
		m.position=pos;m.button_index=MOUSE_BUTTON_LEFT;m.pressed=down
		root.push_input(m,true)
	for i in 40: await physics_frame
	ok=ok and b.claim_count==1 and b.roll_count==1 and g.money==60 and g.special_weapon=="ray_pistol" and g.special_ammo.get("ray_pistol")==8
	var pulse_before:int=g.shots_in_flight.size()
	g.fire()
	ok=ok and g.special_ammo.get("ray_pistol")==7 and g.shots_in_flight.size()==pulse_before+1 and not g.buy_upgrade("ray_pistol")
	touch(pos,true);touch(pos,false)
	ok=ok and b.roll_count==2 and b.claim_count==1 and g.money==30
	print("LIVE_BOX rolls=",b.roll_count," claims=",b.claim_count," cash=",g.money," weights=",counts," pass=",ok)
	var pad_ok:bool=await check_controller(g,b)
	quit(0 if ok and pad_ok else 1)
