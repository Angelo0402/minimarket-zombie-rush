extends "res://tests/open_world_armor_smoke.gd"
## Real Title->Play session; stage balances, target and player positions only.
var failures:Array[String]=[]

func check(v:bool,label:String)->void:
	if not v: failures.append(label)

# Record the renderable parts, not a transform wrapper whose child order can change.
func part_snapshot(mount:Node3D)->Dictionary:
	var result:Dictionary={}
	for part:MeshInstance3D in mount.find_children("*","MeshInstance3D",true,false):
		if part.mesh!=null:
			result[part.get_instance_id()]=[part.mesh,part.material_override]
	return result

func check_stock(mount:Node3D, original:Dictionary, label:String)->void:
	check(not original.is_empty() and part_snapshot(mount)==original,label+" stock geometry/materials")
	for part:MeshInstance3D in mount.find_children("*","MeshInstance3D",true,false):
		check(not part.has_meta("garage_original_finish"),label+" unexpected upgrade")

func check_finish(mount:Node3D,other:Node3D,original:Dictionary,pistol:bool,label:String)->void:
	var parts:=part_snapshot(mount)
	var used:Dictionary={}
	var visible_count:=0
	var saw_gold:=false
	check(mount.is_visible_in_tree() and not other.is_visible_in_tree(),label+" equipped alone")
	check(not parts.is_empty() and parts.size()==original.size(),label+" same part count")
	for id in parts:
		var part:=instance_from_id(id) as MeshInstance3D
		if not original.has(id) or original[id][0]!=part.mesh:
			check(false,label+" geometry replaced")
			continue
		var finish:=part.material_override as StandardMaterial3D
		if finish==null or finish==original[id][1] or used.has(finish):
			check(false,label+" missing or shared upgrade material")
			continue
		used[finish]=true
		if not part.is_visible_in_tree(): continue
		visible_count+=1
		var gold:bool=finish.albedo_color.is_equal_approx(Color("#dfab53"))
		var cyan:bool=finish.albedo_color.is_equal_approx(Color("#52c6d2"))
		check(cyan or (pistol and gold),label+" visible finish color")
		saw_gold=saw_gold or gold
	check(visible_count>0 and (not pistol or saw_gold),label+" visible signature finish")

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
	var pistol_stock:=part_snapshot(g.pistol_mesh)
	var rifle_stock:=part_snapshot(g.rifle_mesh)
	check_stock(g.pistol_mesh,pistol_stock,"pistol")
	check_stock(g.rifle_mesh,rifle_stock,"rifle")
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
	check_finish(g.pistol_mesh,g.rifle_mesh,pistol_stock,true,"pistol purchase")
	var pistol_bought:=part_snapshot(g.pistol_mesh)
	check_stock(g.rifle_mesh,rifle_stock,"unbought rifle")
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
	check_finish(g.rifle_mesh,g.pistol_mesh,rifle_stock,false,"rifle purchase")
	var rifle_bought:=part_snapshot(g.rifle_mesh)
	g.equip(false)
	check_finish(g.pistol_mesh,g.rifle_mesh,pistol_stock,true,"pistol re-equip")
	g.equip(true)
	check_finish(g.rifle_mesh,g.pistol_mesh,rifle_stock,false,"rifle re-equip")
	g.player.position=Vector3(14.5,0,84)
	var up:bool=await ride(g.tower_lift)
	var back:bool=await ride(g.tower_lift)
	check(up and back and g.garage_upgrades.size()==2,"lift persistence")
	check(part_snapshot(g.pistol_mesh)==pistol_bought and part_snapshot(g.rifle_mesh)==rifle_bought,"same exact finishes after swap and lift")
	# The lift wall can legitimately hide the body when the camera compresses.
	g.player.position=Vector3(28,0,136.2)
	g.yaw=-PI/2
	g.move_camera()
	check_finish(g.rifle_mesh,g.pistol_mesh,rifle_stock,false,"rifle after lift")
	var fresh:bool=await enter()
	check(fresh and g.garage_upgrades.is_empty(),"fresh run")
	print("Garage upgrade station failures: ",failures)
	quit(0 if failures.is_empty() else 1)
