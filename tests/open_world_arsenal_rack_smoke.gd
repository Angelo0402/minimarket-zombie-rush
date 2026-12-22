extends "res://tests/open_world_armor_smoke.gd"

func run()->void:
	if not await enter(): quit(1); return
	var rack=g.get("arsenal_rack")
	if not is_instance_valid(rack): push_error("Missing wall Burst rifle rack"); quit(1); return
	g.money=65
	var ok:bool=not rack.purchase() and g.money==65
	g.player.position=Vector3(-5.5,0,8.0)
	g.yaw=0
	ok=ok and not rack.purchase() and g.money==65
	g.player.position=Vector3(-5.5,0,10.45)
	g.yaw=PI
	ok=ok and not rack.purchase() and g.money==65
	g.yaw=0
	var display:Node3D=g.get_node("WallBurstRifle/DisplayBurstRifle")
	ok=ok and display.is_visible_in_tree() and not display.find_children("*","MeshInstance3D",true,false).is_empty() and display.find_children("*","Label3D",true,false).is_empty()
	g.money=34
	ok=ok and not rack.purchase() and not g.upgrades.has("burst_rifle") and g.money==34
	g.money=65
	await process_frame
	await process_frame
	if not rack.action.visible: push_error("Missing contextual Burst rifle action"); quit(1); return
	var count:int=g.shots_in_flight.size()
	var t:=InputEventScreenTouch.new()
	t.index=7
	t.position=rack.action.get_global_rect().get_center()
	t.pressed=true
	g.get_viewport().push_input(t,true)
	t.pressed=false
	g.get_viewport().push_input(t,true)
	ok=ok and g.shots_in_flight.size()==count and g.money==30 and g.upgrades.has("burst_rifle") and g.special_weapon=="burst_rifle" and g.special_ammo.get("burst_rifle",0)==12
	g.fire()
	ok=ok and g.special_ammo.get("burst_rifle",0)==11 and g.shots_in_flight.size()==count+1
	var k:=InputEventKey.new()
	k.keycode=KEY_E
	k.pressed=true
	g.get_viewport().push_input(k,true)
	ok=ok and not rack.purchase() and g.money==30 and g.special_ammo.get("burst_rifle",0)==11
	for i in 20: await process_frame
	ok=ok and g.special_ammo.get("burst_rifle",0)==9
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(g.tower_lift)
	var back:bool=await ride(g.tower_lift)
	ok=ok and up and back and g.money==30 and g.special_weapon=="burst_rifle" and g.special_ammo.get("burst_rifle",0)==9
	print("Burst rifle Title→Play: wall purchase/range/funds/touch, single debit, native shot, no refill and lift persistence: ",ok)
	quit(0 if ok else 1)
