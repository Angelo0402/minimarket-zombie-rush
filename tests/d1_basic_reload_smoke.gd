extends SceneTree

func _initialize()->void:
	call_deferred("run")

func key(code:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	root.push_input(e,true)

func shot(g:Node3D)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=root.get_visible_rect().size*0.5
	root.push_input(e,true)
	var off:=e.duplicate() as InputEventMouseButton
	off.pressed=false
	root.push_input(off,true)

func touch_button(p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=8
	e.pressed=down
	e.position=p
	root.push_input(e,true)

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	g.wave_mode=true
	g.district=1
	root.add_child(g)
	g.intro_playing=false
	g.set_process(false)
	g.wave_queue.clear()
	for a in g.wave_actors:
		a.queue_free()
	g.wave_actors.clear()
	var max_mag:int=g.PISTOL_CAPACITY
	g.refresh()
	assert(g.pistol_ammo==max_mag and g.mobile_combat_hud.reserve_rounds==-1)
	for _i in max_mag:
		g.fire_cd=0.0
		shot(g)
	assert(g.pistol_ammo==0 and g.reload_state.kind==&"pistol" and not g.using_rifle)
	var total:float=g.reload_state.duration_total
	var count:int=g.shots_in_flight.size()
	g.fire_cd=0.0
	shot(g)
	key(KEY_R)
	assert(g.shots_in_flight.size()==count and g.reload_state.duration_left==total)
	g._process(total*0.51)
	var hand:Node3D=g.player.get_node("Body/ArmR/Elbow/Hand")
	assert(hand.position.y< -0.025 and g.pistol_ammo==0)
	g._process(total*0.51)
	assert(g.pistol_ammo==max_mag and g.reload_state.kind==&"" and g.mobile_combat_hud.reserve_rounds==-1)
	g.player.position=Vector3(0,0,5.05)
	g._process(0.01)
	assert(not is_instance_valid(g.rifle_drop) and g.using_rifle and g.rifle_ammo==30 and g.rifle_reserve==30)
	for _i in 4:
		g.fire_cd=0.0
		shot(g)
	assert(g.rifle_ammo==26 and g.rifle_reserve==30)
	var b:Button=g.reload_state.button
	var p:=b.get_global_rect().get_center()
	touch_button(p,true)
	touch_button(p,false)
	assert(g.reload_state.kind==&"rifle" and g.rifle_ammo==26 and g.rifle_reserve==30)
	g._process(g.reload_state.duration_total+0.01)
	assert(g.rifle_ammo==30 and g.rifle_reserve==26 and g.using_rifle and g.mobile_combat_hud.reserve_rounds==26)
	for _i in 30:
		g.fire_cd=0.0
		shot(g)
	assert(g.using_rifle and g.rifle_ammo==0 and g.rifle_reserve==26 and g.reload_state.kind==&"rifle")
	g._process(g.reload_state.duration_total+0.01)
	assert(g.rifle_ammo==26 and g.rifle_reserve==0 and g.using_rifle)
	for _i in 26:
		g.fire_cd=0.0
		shot(g)
	assert(not g.using_rifle and g.reload_state.kind==&"" and g.rifle_ammo==0 and g.rifle_reserve==0)
	assert(g.refill_owned_ammo() and g.rifle_ammo==30 and g.rifle_reserve==30)
	assert(g.buy_upgrade("smg")==false) # zero wallet remains untouched
	g.money=30
	assert(g.buy_upgrade("smg") and g.special_weapon=="smg")
	key(KEY_R)
	assert(g.reload_state.kind==&"" and g.special_ammo.smg==20)
	print("D1 RELOAD PASS: native infinite handgun, rifle 30+30, R/touch, pose, true fallback, Max Ammo and SMG")
	quit()
