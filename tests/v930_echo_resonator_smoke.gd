extends SceneTree

func _initialize()->void:
	run.call_deferred()

func touch(p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=3
	e.position=p
	e.pressed=down
	root.push_input(e,true)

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
	var slots:=[0,0,0,0,0,0]
	for n in range(1,10001): slots[b.reward_slot(n)]+=1
	ok=ok and slots==[4500,3000,1700,325,150,325]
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
	# Force the new Ultra reward while retaining the actual purchase path.
	var rng:=RandomNumberGenerator.new()
	for seed_value in 10000:
		rng.seed=seed_value
		if b.reward_slot(rng.randi_range(1,10000))==5:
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
	ok=ok and b.claim_count==1 and b.roll_count==1 and g.money==60 and g.special_weapon=="echo_resonator"
	var charges:int=g.special_ammo.get("echo_resonator",0)
	ok=ok and charges==4 and not g.buy_upgrade("echo_resonator")
	ok=ok and charges>0 and charges<32
	for shot in range(mini(charges,32)):
		g.call_deferred("fire")
		await process_frame
		await physics_frame
		ok=ok and int(g.special_ammo.get("echo_resonator",0))==charges-shot-1
		for i in 120: await physics_frame
	ok=ok and g.money>=60 and b.claim_count==1 and b.roll_count==1 and g.special_weapon.is_empty()
	print("LIVE_ECHO charges=",charges," cash=",g.money," slots=",slots," pass=",ok)
	quit(0 if ok else 1)
