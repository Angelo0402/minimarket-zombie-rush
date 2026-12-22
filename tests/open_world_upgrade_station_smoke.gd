extends "res://tests/open_world_armor_smoke.gd"
## Real Title->Play session; stage balances, target and player positions only.
var failures:Array[String]=[]

func check(v:bool,label:String)->void:
	if not v: failures.append(label)

func key_e()->void:
	var e:=InputEventKey.new()
	e.keycode=KEY_E
	e.pressed=true
	g.get_viewport().push_input(e,true)
	e.pressed=false
	g.get_viewport().push_input(e,true)

func launch(rifle:bool)->Dictionary:
	g.launch_shot(Vector3(28,1.25,136.2),rifle)
	return g.shots_in_flight.back()

func strike(s:Dictionary,target:Node3D)->int:
	var dir:Vector3=s.velocity.normalized()
	target.position=s.node.position+dir*1.5-Vector3.UP
	var before:int=target.get_meta("hp")
	g.advance_shots(0.13)
	return before-int(target.get_meta("hp"))

func run()->void:
	if not await enter(): quit(1); return
	g.money=140
	check(not g.buy_garage_upgrade(),"remote purchase")
	g.player.position=Vector3(32,0,136.2)
	g.yaw=PI/2
	check(not g.buy_garage_upgrade(),"wrong facing")
	g.yaw=-PI/2
	g.money=49
	g.garage_station._process(0.0)
	check(g.garage_station.action.visible and g.garage_station.action.disabled,"low funds feedback")
	check(not g.buy_garage_upgrade() and g.money==49,"insufficient funds")
	g.money=140
	await process_frame
	g.spawn_wave_actor("brute",Vector3(26,0,138),0)
	var brute:Node3D=g.wave_actors.back()
	var old:=launch(false)
	var base:int=old.damage
	var xp:Dictionary=g.arcade_weapon_xp.status("pistol").duplicate(true)
	var rarity:String=g.active_weapon_rarity()
	var ammo_snapshot:Array=[g.ammo,g.pistol_ammo,g.rifle_ammo]
	var count:int=g.shots_in_flight.size()
	var touch:=InputEventScreenTouch.new()
	touch.index=7
	touch.position=g.garage_station.action.get_global_rect().get_center()
	touch.pressed=true
	g.get_viewport().push_input(touch,true)
	touch.pressed=false
	g.get_viewport().push_input(touch,true)
	key_e()
	check(g.money==90 and g.garage_upgrades.has("pistol"),"one touch debit")
	check(g.shots_in_flight.size()==count and old.damage==base,"old shot snapshot or accidental fire")
	check(ammo_snapshot==[g.ammo,g.pistol_ammo,g.rifle_ammo] and g.active_weapon_rarity()==rarity and g.arcade_weapon_xp.status("pistol")==xp,"ammo, rarity or mastery mutation")
	check(strike(old,brute)==base,"baseline projectile impact")
	g.player.position=Vector3(28,0,136.2)
	g.move_camera()
	g.fire()
	if g.shots_in_flight.is_empty(): print("No normal shot"); quit(1); return
	var upgraded:Dictionary=g.shots_in_flight.back()
	check(upgraded.damage==base+1 and strike(upgraded,brute)==base+1,"upgraded pistol impact")
	g.player.position=g.rifle_drop.position
	g._process(.01)
	check(g.using_rifle and g.weapon_collected,"native rifle pickup")
	g.player.position=Vector3(32,0,136.2)
	g.yaw=-PI/2
	var rifle_before:=launch(true)
	var rifle_base:int=rifle_before.damage
	g.advance_shots(2.)
	key_e()
	key_e()
	check(g.money==40 and g.garage_upgrades.has("rifle"),"rifle E purchase")
	var rifle_after:=launch(true)
	check(rifle_after.damage==rifle_base+1,"rifle damage")
	g.equip(false)
	check(g.pistol_mesh.visible and g.pistol_mesh.get_child(0).has_meta("garage_original_finish"),"pistol finish")
	g.equip(true)
	check(g.rifle_mesh.visible and g.rifle_mesh.get_child(0).has_meta("garage_original_finish"),"rifle finish")
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(g.tower_lift)
	var back:bool=await ride(g.tower_lift)
	check(up and back and g.garage_upgrades.size()==2,"lift persistence")
	var fresh:bool=await enter()
	check(fresh and g.garage_upgrades.is_empty(),"fresh run")
	print("Garage upgrade station failures: ",failures)
	quit(0 if failures.is_empty() else 1)
