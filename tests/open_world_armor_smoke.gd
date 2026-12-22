extends "res://tests/open_world_paid_gate_smoke.gd"

func ride(lift)->bool:
	if not lift.request(): return false
	for i in 400:
		await process_frame
		if not lift.riding: return true
	return false

func run()->void:
	if not await enter(): quit(1); return
	var start_hp:int=g.health
	var ok:bool=g.armor_points==0 and g.armor_hud.current==0
	g.money=70 # Seed only the test wallet and approach position.
	ok=ok and not g.buy_solo_armor() and g.money==70
	g.player.position=Vector3(-2.5,0,8.)
	ok=ok and not g.buy_solo_armor() and g.money==70
	g.player.position=Vector3(-2.5,0,10.1)
	g.money=29
	await process_frame
	ok=ok and not g.armor_shop.purchase() and g.money==29
	g.money=70
	var shots:int=g.shots_in_flight.size()
	var touch:=InputEventScreenTouch.new()
	touch.index=7
	touch.position=g.armor_shop.action.get_global_rect().get_center()
	touch.pressed=true
	g.get_viewport().push_input(touch,true)
	touch.pressed=false
	g.get_viewport().push_input(touch,true)
	ok=ok and g.money==40 and g.armor_points==40 and g.armor_hud.current==40
	var key:=InputEventKey.new()
	key.keycode=KEY_E
	key.pressed=true
	g._input(key)
	ok=ok and g.money==40 and g.shots_in_flight.size()==shots
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(g.tower_lift)
	var back:bool=await ride(g.tower_lift)
	ok=ok and up and back and g.armor_points==40
	g.player.position=Vector3(0,0,16.1)
	if not await clear_round(): quit(1); return
	g.wave=4 # Enter the live special round via normal timer.
	g.process_wave(g.wave_delay+.01)
	for i in 300:
		if not g.wave_actors.is_empty(): break
		g.process_wave(1./60.)
	if g.wave_actors.is_empty(): quit(1); return
	var dog:Node3D=g.wave_actors[0]
	dog.position=g.player.position+Vector3(.9,0,0)
	var hp:int=g.health
	var flinches:int=g.flinch_count
	ok=ok and dog.has_meta("firehound") and g.armor_points==40
	g.hit_wave_enemy(dog,dog.position,999)
	ok=ok and g.armor_points==38 and g.health==hp and g.armor_hud.current==38 and g.flinch_count==flinches+1
	g.player.position=Vector3(-2.5,0,10.1)
	var partial_cash:int=g.money
	g.get_viewport().push_input(key,true)
	ok=ok and g.armor_points==40 and g.money==partial_cash-30
	g.hurt_player(43)
	ok=ok and g.armor_points==0 and g.health==hp-3 and g.armor_hud.current==0
	g.player.position=Vector3(-2.5,0,10.1)
	g.money=30
	ok=ok and g.buy_solo_armor() and g.armor_points==40
	var fresh:bool=await enter()
	ok=ok and fresh and g.armor_points==0 and g.armor_hud.current==0 and g.health==start_hp
	print("Armor Title->Play purchase, duplicate, lift, wave, dog absorption, overflow and fresh run: ",ok)
	quit(0 if ok else 1)
