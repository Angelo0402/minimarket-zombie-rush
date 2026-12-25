extends "res://main.gd"
## Open-world-only hooks; older campaign and multiplayer keep the original game script.
const ServiceGate:=preload("res://levels/open_world_paid_gate.gd")
var service_gate:Node
var armor_hud:Control
var armor_shop:Node
var garage_station:Node
var garage_upgrades:Dictionary={}
const GARAGE_PRICE:=50
var arsenal_rack:Node
var armor_points:=0
const ARMOR_CAP:=40
const ARMOR_PRICE:=30

func can_offer_garage_upgrade()->bool:
	if not is_instance_valid(garage_station) or not garage_station.in_range(): return false
	var key:=arcade_weapon_key()
	if key not in ["pistol","rifle"] or (key=="rifle" and not weapon_collected): return false
	return not garage_upgrades.has(key)

func can_buy_garage_upgrade()->bool:
	return can_offer_garage_upgrade() and money>=GARAGE_PRICE

func buy_garage_upgrade()->bool:
	if coop_is_guest() and not coop_grant_apply:
		if can_offer_garage_upgrade(): coop_request("garage:d1")
		return false
	if not can_offer_garage_upgrade() or (not coop_grant_apply and money<GARAGE_PRICE): return false
	var key:=arcade_weapon_key()
	if not coop_grant_apply: money-=GARAGE_PRICE
	garage_upgrades[key]=true
	sync_weapon()
	refresh()
	return true

func sync_weapon()->void:
	super.sync_weapon()
	if not garage_upgrades.is_empty():
		preload("res://levels/open_world_upgrade_look.gd").sync(self,garage_upgrades)

func launch_shot(muzzle:Vector3,rifle_shot:bool,mode:String="")->void:
	var previous:=shots_in_flight.size()
	super.launch_shot(muzzle,rifle_shot,mode)
	if mode.is_empty() and shots_in_flight.size()==previous+1:
		var shot:Dictionary=shots_in_flight[previous]
		if garage_upgrades.has(shot["weapon_key"]):
			shot["damage"]=int(shot["damage"])+1

func buy_solo_armor()->bool:
	if coop_is_guest() and not coop_grant_apply:
		if is_instance_valid(armor_shop) and armor_shop.in_range() and armor_points<ARMOR_CAP: coop_request("armor:d1")
		return false
	if not is_instance_valid(armor_shop) or not armor_shop.in_range() or armor_points>=ARMOR_CAP or (not coop_grant_apply and money<ARMOR_PRICE):
		return false
	if not coop_grant_apply: money-=ARMOR_PRICE
	armor_points=ARMOR_CAP
	refresh()
	return true

func hurt_player(amount:int,attacker:=Vector3.INF)->void:
	if amount<=0 or health<=0: return
	var absorbed:=mini(armor_points,amount)
	armor_points-=absorbed
	if amount>absorbed:
		super.hurt_player(amount-absorbed,attacker)
	elif absorbed>0:
		flinch(attacker,amount)
		if attacker.is_finite() and is_instance_valid(combat_feedback_hud):
			combat_feedback_hud.show_hit(attacker)
		hero_react("grunt",2)
	if absorbed>0: refresh()

func refresh()->void:
	super.refresh()
	if is_instance_valid(armor_hud): armor_hud.sync(armor_points,ARMOR_CAP)


func _ready()->void:
	super._ready()
	if is_open_world_run() and has_node("OpenWorldNorth") and is_instance_valid(ui):
		service_gate=ServiceGate.new()
		service_gate.setup(self)
		armor_shop=preload("res://levels/open_world_armor_shop.gd").new()
		armor_shop.setup(self)
		arsenal_rack=preload("res://levels/open_world_arsenal_rack.gd").new()
		arsenal_rack.setup(self)
		garage_station=preload("res://levels/open_world_upgrade_station.gd").new()
		garage_station.setup(self)
		if is_instance_valid(night_hud):
			armor_hud=preload("res://levels/open_world_armor_hud.gd").attach(night_hud)
			armor_hud.sync(armor_points,ARMOR_CAP)
		for child in get_children():
			if child is WorldEnvironment:
				firehound_weather=HoundWeather.new()
				firehound_weather.setup(self,child.environment)
				break

func _input(e:InputEvent)->void:
	if is_instance_valid(service_gate) and service_gate.handle(e):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(armor_shop) and armor_shop.handle(e):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(arsenal_rack) and arsenal_rack.handle(e):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(garage_station) and garage_station.handle(e):
		get_viewport().set_input_as_handled()
		return
	super._input(e)

func constrain_move(old:Vector3,target:Vector3)->Vector3:
	var expand:=get_node_or_null("OpenWorldExpand")
	if expand and (expand.contains(old) or expand.contains(target)):
		var opened:=super.constrain_move(old,target)
		return expand.constrain(old,opened)
	if not is_instance_valid(service_gate) or minf(old.x,target.x)>-7.9 or minf(old.z,target.z)>92.0 or maxf(old.z,target.z)<88.5:
		return super.constrain_move(old,target)
	# Sweep each axis in small steps so a long dash cannot tunnel through the locked panel.
	var p:=Vector3(old.x,target.y,old.z)
	var steps:=maxi(1,ceili(Vector2(target.x-old.x,target.z-old.z).length()/.23))
	var delta:=(target-old)/float(steps)
	for i in steps:
		var x:=p+Vector3(delta.x,0,0)
		if not service_gate.blocks_walk(x): p=super.constrain_move(p,x)
		var z:=p+Vector3(0,0,delta.z)
		if not service_gate.blocks_walk(z): p=super.constrain_move(p,z)
	return p

# Solo dog-only rounds. The same base director owns cap, reward,
# contact timing and wave completion; no secondary list of live enemies.
const CrawlerMesh:=preload("res://levels/open_world_weighted_crawler_mesh.gd")
const CrawlerPose:=preload("res://levels/open_world_weighted_crawler_pose.gd")
const CrawlerArt:=preload("res://levels/open_world_crawler_art.gd")
var last_crawler_blast:=-1
const HoundArt:=preload("res://dog_round_visual.gd")
const HoundSpawn:=preload("res://levels/open_world_firehound_spawn.gd")
const HoundHit:=preload("res://levels/open_world_firehound_hit.gd")
const HoundWeather:=preload("res://levels/open_world_firehound_weather.gd")
var firehound_weather:Node
const BossSkin:=preload("res://levels/open_world_boss_skin.gd")
const BossFire:=preload("res://levels/open_world_boss_fire.gd")
const BossMotion:=preload("res://levels/open_world_boss_motion.gd")
const BossSpawn:=preload("res://levels/open_world_boss_spawn.gd")
const BossArt:=preload("res://levels/reference_rooftop_brute_art.gd")
const CustodianSkin:=preload("res://levels/open_world_custodian_skin.gd")
const CustodianMotion:=preload("res://levels/open_world_custodian_motion.gd")
const CustodianDeath:=preload("res://levels/open_world_custodian_death.gd")
const STREET_BOSS_HP:=28
const STREET_BOSS_SCALE:=1.75
var street_boss_scheduled_round:=-1
const DOG_COUNTS:={5:8,10:12,15:16}
const DOG_HP:={5:4,10:5,15:6}

func is_hound_round()->bool:
	return is_open_world_run() and DOG_COUNTS.has(wave)

func is_mixed_hound_round()->bool:
	return is_open_world_run() and wave>15

func start_wave()->void:
	if coop_is_guest():
		wave_queue.clear(); wave_delay=-1.0; announce("ROUND %d"%wave); return
	if is_open_world_run() and wave==11 and street_boss_scheduled_round==wave:
		return # A duplicate start cannot discard the reserved boss or reopen the wave.
	if not is_hound_round():
		if is_instance_valid(firehound_weather): firehound_weather.finish()
		super.start_wave()
		if is_mixed_hound_round():
			var midpoint:=floori(wave_queue.size()*0.5)
			wave_queue.insert(midpoint,"firehound")
			wave_queue.push_front("firehound")
		if is_open_world_run() and wave==11 and street_boss_scheduled_round!=wave:
			street_boss_scheduled_round=wave
			wave_queue.push_front("street_custodian")
			wave_queue.push_front("street_boss")
			announce("ROUND 11  •  TWO BOSSES INCOMING")
		return
	grenades=2
	wave_queue.clear()
	for i in int(DOG_COUNTS[wave]): wave_queue.append("firehound")
	horde_spawned=0
	horde_seen_waits=0
	horde_delay=.55
	wave_delay=-1.0
	groan_cd=.4
	if is_instance_valid(firehound_weather): firehound_weather.begin(wave)
	announce("ROUND %d  •  FIREHOUNDS"%wave)

const WalkerSkin:=preload("res://levels/open_world_walker_skin.gd")
const WalkerWindow:=preload("res://levels/open_world_walker_window_pose.gd")
const WalkerGround:=preload("res://levels/open_world_walker_ground_pose.gd")
const WalkerMotion:=preload("res://levels/open_world_walker_motion.gd")

func spawn_wave_actor(kind:String,where:Vector3,i:int,is_roof_boss:=false,force_ground:=false)->void:
	var before:=wave_actors.size()
	super.spawn_wave_actor(kind,where,i,is_roof_boss,force_ground)
	# All ordinary solo D1 humanoids share the validated presentation.
	if kind not in ["walker","runner","brute"] or is_roof_boss or not is_open_world_run() or district!=1 or night_district or wave_actors.size()!=before+1: return
	var actor:Node3D=wave_actors.back()
	if actor.has_meta(&"firehound") or actor.has_meta(&"roof_boss") or actor.has_meta(&"street_boss"): return
	var allow_muse:=true # old CC0 fallback slots deleted 2026-12-22
	if kind=="brute":
		# Do not equip a generic walker on failure: keep the original industrial brute.
		if allow_muse and actor.has_meta(&"d1_heavy_vest") and preload("res://levels/open_world_muse_zombie_skin.gd").equip(actor,true):
			if actor.has_meta(GroundEmergence.ACTIVE):
				actor.set_meta(&"walker_ground_presenting",true)
				WalkerGround.apply(actor,0.)
			else:WalkerMotion.tick(actor,0.)
		return
	var window_route=d1_window_route_for_actor(actor)
	if kind=="walker" and is_instance_valid(window_route):
		var initial_visibility:=actor.visible
		actor.hide()
		if WalkerSkin.equip(actor,allow_muse):
			actor.set_meta(&"walker_window_presenting",true)
			if actor.has_meta(GroundEmergence.ACTIVE):
				actor.set_meta(&"walker_ground_presenting",true)
				WalkerGround.apply(actor,0.)
			else:WalkerWindow.apply(actor,window_route,0.0)
		actor.visible=initial_visibility
		return
	if actor.has_meta(GroundEmergence.ACTIVE):
		var was_visible:=actor.visible
		actor.hide()
		if WalkerSkin.equip(actor,allow_muse):
			actor.set_meta(&"walker_ground_presenting",true)
			WalkerGround.apply(actor,0.)
		actor.visible=was_visible
	elif WalkerSkin.equip(actor,allow_muse):
		WalkerMotion.tick(actor,0.0)

func update_horde(dt:float)->void:
	var expand:=get_node_or_null("OpenWorldExpand")
	if expand and is_open_world_run() and expand.contains(player.position) and not wave_queue.is_empty() and wave_actors.size()<HORDE_CAP:
		horde_delay=maxf(0.0,horde_delay-dt)
		if horde_delay<=0.0:
			var site:Vector3=expand.spawn_site(player.position,horde_spawned)
			if site.is_finite():
				spawn_wave_actor(wave_queue[0],site,horde_spawned%3,false,false)
				wave_queue.pop_front()
				horde_delay=HORDE_PACKET_DELAY
				return
	if is_open_world_run() and wave==11 and not wave_queue.is_empty() and wave_queue[0] in ["street_boss","street_custodian"]:
		# Both street bosses are too tall for the landing; reserve each safely.
		if at_tower_landing():
			if banner_left<=0.0:announce("BOSSES IN STREET  •  RETURN VIA LIFT",2.0)
			return
		horde_delay=maxf(0.,horde_delay-dt)
		if horde_delay>0. or wave_actors.size()>=HORDE_CAP: return
		var boss_site:=BossSpawn.select(self)
		if not boss_site.is_finite():
			horde_delay=.35
			return
		var is_custodian:bool=wave_queue[0]=="street_custodian"
		super.spawn_wave_actor("brute",boss_site,horde_spawned%3,false,false)
		var boss:Node3D=wave_actors.back()
		boss.name="StreetCustodian" if is_custodian else "StreetBoss"
		boss.set_meta("street_boss",true)
		if is_custodian:boss.set_meta("custodian_boss",true)
		boss.set_meta("street_boss_spawn",boss_site)
		boss.set_meta("hp",STREET_BOSS_HP)
		boss.scale=Vector3.ONE*STREET_BOSS_SCALE
		if is_custodian:
			# Exact reviewed asset only. No replacement of the Foreman or ordinary enemies.
			if CustodianSkin.equip(boss):
				GroundEmergence.begin(boss)
				CustodianMotion.tick(boss,0.)
			else:
				# Corrupt/missing resource must not stall the wave. The native brute
				# remains a defeatable independent boss, while QA fails the art gate.
				boss.set_meta("custodian_skin_failed",true)
				push_error("Custodian approved GLB mount failed")
		else:
			BossArt.equip(self,boss)
			if BossSkin.equip(boss): BossMotion.tick(boss,0.)
		wave_queue.pop_front()
		horde_delay=HORDE_PACKET_DELAY
		announce("BOSS  •  THE CUSTODIAN" if is_custodian else "BOSS  •  THE FOREMAN",2.0)
		return
	if not is_hound_round() and not (is_mixed_hound_round() and not wave_queue.is_empty() and wave_queue[0]=="firehound"):
		super.update_horde(dt)
		return
	if wave_queue.is_empty(): return
	horde_delay=maxf(0.,horde_delay-dt)
	if horde_delay>0. or wave_actors.size()>=HORDE_CAP: return
	var site:Vector3=TowerCombat.select_room(self,false).site if at_tower_landing() else HoundSpawn.select(self)
	if not site.is_finite():
		horde_delay=.35
		return
	var actor:=Node3D.new()
	actor.name="Firehound"
	add_child(actor)
	actor.position=site
	# Runner owns authoritative chase and exactly-one 8 HP contact timeline.
	actor.set_meta("kind","runner")
	actor.set_meta("firehound",true)
	if at_tower_landing():
		actor.set_meta(TowerCombat.LOCAL_META,true)
		actor.set_meta(TowerCombat.FLOOR_META,tower_floor_id())
	actor.set_meta("hp",int(DOG_HP.get(wave,6)))
	actor.set_meta("speed",2.52)
	actor.set_meta("recoil",0.)
	actor.set_meta("swing",.38)
	actor.set_meta("attack",-1.)
	actor.set_meta("anim_clock",float(horde_spawned)*1.64)
	actor.set_meta("alarm_slot",horde_spawned)
	var dog_visual:=HoundArt.build()
	actor.add_child(dog_visual)
	preload("res://levels/open_world_firehound_weighted.gd").equip(dog_visual)
	actor.rotation.y=atan2(player.position.x-site.x,player.position.z-site.z)
	wave_actors.append(actor)
	horde_spawned+=1
	wave_queue.pop_front()
	horde_delay=HORDE_PACKET_DELAY

# The base loop skips process_wave in the lift. Discard a live cast on transfer
# rather than leaving an armed fireball on the street until the player returns.
func _process(dt:float)->void:
	if changing_map or resetting_run or chapter_transfer_active or (is_instance_valid(tower_lift) and (tower_lift.riding or at_tower_landing())):
		for actor in wave_actors:
			if is_instance_valid(actor) and actor.get_meta(&"street_boss",false) and (BossFire.planted(actor) or actor.has_meta(&"boss_fire_ball") or actor.has_meta(&"boss_fire_impact")):
				BossFire.clear(actor)
	super._process(dt)

func process_wave(dt:float)->void:
	if coop_is_guest():
		super.process_wave(dt); return
	if at_tower_landing() and banner_left<=0.0:
		var parked_boss:=false
		var local_enemy:=false
		for actor in wave_actors:
			if not is_instance_valid(actor):continue
			parked_boss=parked_boss or bool(actor.get_meta(&"street_boss",false))
			local_enemy=local_enemy or tower_actor_active(actor)
		if parked_boss and not local_enemy:announce("BOSSES IN STREET  •  RETURN VIA LIFT",2.0)
	if is_instance_valid(firehound_weather):
		if is_hound_round() and wave_queue.is_empty() and wave_actors.is_empty():
			firehound_weather.finish()
		firehound_weather.tick(dt)
	# Native brute melee owns the swing clock. Hold it only during a planted cast.
	for actor in wave_actors:
		if is_instance_valid(actor) and actor.get_meta(&"street_boss",false) and BossFire.planted(actor):
			actor.set_meta(&"swing",maxf(float(actor.get_meta(&"swing",0.)),dt+0.001))
	super.process_wave(dt)
	for actor in wave_actors:
		if not tower_actor_active(actor):continue
		if is_instance_valid(actor) and actor.has_meta(&"crawler"):
			CrawlerArt.pose(actor)
			if actor.has_meta(&"weighted_crawler"): CrawlerPose.tick(actor,dt)
		elif is_instance_valid(actor) and actor.has_meta(&"walker_player"):
			if actor.has_meta(&"walker_ground_presenting"):
				if actor.has_meta(GroundEmergence.ACTIVE):
					WalkerGround.apply(actor,clampf(float(actor.get_meta(GroundEmergence.ACTIVE))/GroundEmergence.DURATION,0.,1.))
				else:
					WalkerGround.apply(actor,1.0)
					actor.remove_meta(&"walker_ground_presenting")
			elif actor.has_meta(&"walker_window_presenting"):
				var route=d1_window_route_for_actor(actor)
				if is_instance_valid(route):
					WalkerWindow.apply(actor,route,dt)
				else:
					WalkerWindow.release(actor)
					actor.remove_meta(&"walker_window_presenting")
			else:
				WalkerMotion.tick(actor,dt)
		elif is_instance_valid(actor) and actor.get_meta(&"street_boss",false):
			if actor.get_meta(&"custodian_boss",false) and actor.has_meta(&"boss_player"):
				if actor.has_meta(GroundEmergence.ACTIVE):
					CustodianMotion.tick(actor,dt)
					continue
				CustodianMotion.prepare_fire_pose(actor,dt)
			BossFire.tick(self,actor,dt)
			if health<=0 and not coop_active():
				if not resetting_run: restart_run()
				return
			if actor.has_meta(&"boss_player"):
				if actor.get_meta(&"custodian_boss",false): CustodianMotion.tick(actor,dt)
				else: BossMotion.tick(actor,dt)

func zombie_voice(actor:Node3D,event:String,delay:=0.0)->void:
	if not is_instance_valid(actor) or actor.has_meta("firehound"): return
	super.zombie_voice(actor,event,delay)

func collapse_limbs(fallen:Node3D,fall:Tween)->void:
	var route=d1_window_route_for_actor(fallen)
	if is_instance_valid(route):route.release_route()
	if fallen.has_meta(&"walker_window_presenting"):
		WalkerWindow.release(fallen)
		fallen.remove_meta(&"walker_window_presenting")
	if fallen.get_meta(&"street_boss",false): BossFire.clear(fallen)
	if not fallen.has_meta("firehound"):
		if fallen.has_meta(&"weighted_crawler"): CrawlerPose.death(fallen,fall)
		elif fallen.has_meta(&"walker_player"): WalkerMotion.death(fallen,fall)
		super.collapse_limbs(fallen,fall)
		if fallen.has_meta(&"boss_player"):
			if fallen.get_meta(&"custodian_boss",false): CustodianDeath.play(fallen,fall)
			else: BossMotion.death(fallen,fall)

func blood_hit(actor:Node3D,where:Vector3,lethal:bool)->void:
	super.blood_hit(actor,where,lethal)
	if actor.has_meta("firehound"):
		var stain:=actor.get_node_or_null("HitStain") as Node3D
		if stain: stain.hide()

func nearest_contact(a:Vector3,b:Vector3,solid_only:=false)->Dictionary:
	if solid_only or not (is_hound_round() or (is_open_world_run() and wave>5)):
		return super.nearest_contact(a,b,solid_only)
	var contact:=super.nearest_contact(a,b,true)
	var segment:=b-a
	var d2:=segment.length_squared()
	if d2<0.000001: return contact
	var margin:=CONTACT_TIE_DISTANCE/sqrt(d2)
	for actor in wave_actors:
		if not tower_actor_active(actor) or actor.has_meta(GroundEmergence.ACTIVE): continue
		var hit:Variant
		if actor.has_meta("firehound"):
			hit=HoundHit.intersect(actor,a,b)
		elif actor.has_meta(&"crawler"):
			var local_a:Vector3=actor.to_local(a)
			var local_b:Vector3=actor.to_local(b)
			var box:=AABB(Vector3(-.55,.02,-.57),Vector3(1.1,.80,1.57))
			var local_hit:Variant=local_a if box.has_point(local_a) else box.intersects_segment(local_a,local_b)
			if local_hit is Vector3: hit=actor.to_global(local_hit)
		else:
			var bounds:=AABB(actor.position+Vector3(-0.49,0.07,-0.39)*actor.scale,Vector3(0.98,1.70,0.78)*actor.scale)
			hit=a if bounds.has_point(a) else bounds.intersects_segment(a,b)
		if hit is Vector3:
			var t:float=(hit-a).dot(segment)/d2
			if t<float(contact.t)-(margin if contact.kind!=0 and contact.kind!=2 else 0.):
				contact={"point":hit,"kind":2,"t":t,"actor":actor}
	return contact

const HoundRewards:=preload("res://levels/open_world_firehound_rewards.gd")
const HOUND_BLAST_RADIUS:=1.85
func hit_grenade_enemy(actor:Node3D,where:Vector3,damage:int,travel:=Vector3.ZERO)->void:
	if not tower_actor_active(actor):return
	var live:=damage>0 and is_instance_valid(actor) and wave_actors.has(actor) and not actor.has_meta(GroundEmergence.ACTIVE)
	var lethal:bool=live and int(actor.get_meta("hp"))<=damage
	# Reserve at most one eligible conversion per actual blast; do not count a kill.
	if lethal and is_open_world_run() and wave>5 and int(fx.blasts)!=last_crawler_blast and actor.get_meta("kind","") in ["walker","runner"] and not actor.has_meta(&"firehound") and not actor.has_meta(&"crawler") and not is_instance_valid(d1_window_route_for_actor(actor)):
		last_crawler_blast=int(fx.blasts)
		actor.set_meta(&"crawler",true)
		actor.set_meta("hp",2)
		actor.set_meta("speed",.48)
		ZombieAttackTimeline.cancel(actor)
		var kept:=false
		if actor.has_meta(&"walker_mesh") and actor.has_meta(&"walker_rig"):
			var mesh:MeshInstance3D=actor.get_meta(&"walker_mesh")
			var rig:Skeleton3D=actor.get_meta(&"walker_rig")
			var upper:ArrayMesh=CrawlerMesh.cut(mesh,rig)
			if upper:
				mesh.mesh=upper
				kept=CrawlerPose.setup(actor)
		if kept:
			actor.set_meta(&"weighted_crawler",true)
		else:
			WalkerSkin.restore(actor)
		CrawlerArt.equip(actor)
		return
	hit_wave_enemy(actor,where,damage,travel)

func hit_wave_enemy(actor:Node3D,where:Vector3,damage:int,travel:=Vector3.ZERO,weapon_key:String="",killer_peer:=0)->void:
	if not tower_actor_active(actor):return
	var live:=damage>0 and is_instance_valid(actor) and wave_actors.has(actor) and not actor.has_meta(GroundEmergence.ACTIVE)
	var lethal:bool=live and int(actor.get_meta("hp"))<=damage
	var dog:bool=lethal and actor.has_meta("firehound")
	var death_pos:Vector3=actor.position if lethal else Vector3.ZERO
	super.hit_wave_enemy(actor,where,damage,travel,weapon_key,killer_peer)
	if not dog or wave_actors.has(actor): return
	HoundArt.defeat(self,actor,true)
	if is_hound_round() and wave_actors.is_empty() and wave_queue.is_empty():
		HoundRewards.guaranteed_gold(self,death_pos)
	if health>0 and (not is_instance_valid(tower_lift) or not tower_lift.riding) and player.position.distance_squared_to(death_pos)<=HOUND_BLAST_RADIUS*HOUND_BLAST_RADIUS:
		var clear:bool=int(nearest_contact(death_pos+Vector3.UP*.55,player.position+Vector3.UP*.55,true).kind)==0
		if clear:
			hurt_player(2,death_pos)
			if health<=0:
				if not resetting_run: restart_run()
	refresh()

const YardChase:=preload("res://levels/open_world_service_yard_route.gd")
func step_around_cars(actor:Node3D,heading:Vector3,distance:float,goal:=Vector3.INF)->void:
	if actor.get_meta(&"street_boss",false) and BossFire.planted(actor): return
	if at_tower_landing():
		TowerCombat.advance_actor(self,actor,heading,distance,goal)
		return
	var waypoint:=Vector3.INF
	if is_instance_valid(player) and not at_tower_landing() and goal.is_equal_approx(player.position):
		waypoint=YardChase.boss_portal(actor.position,player.position) if actor.get_meta(&"street_boss",false) else YardChase.portal(actor.position,player.position)
	var stage:=0
	if waypoint.is_finite():
		stage=1+YardChase.region(actor.position)*3+YardChase.region(player.position)
	if stage!=int(actor.get_meta(&"yard_chase_stage",0)):
		if actor.has_meta(EnemyCover.NEXT_CORNER): actor.remove_meta(EnemyCover.NEXT_CORNER)
		actor.set_meta(&"yard_chase_stage",stage)
	if actor.get_meta(&"street_boss",false) and actor.position.z>125. and actor.position.z<148. and (YardChase.region(actor.position)>0 or waypoint.is_finite()):
		var h:Vector3=(waypoint-actor.position).normalized() if waypoint.is_finite() else heading
		var remaining:=minf(distance,4.)
		while remaining>.0001:
			var stride:=minf(.16,remaining)
			remaining-=stride
			var old:=actor.position
			var step:=h*stride
			var moved:=false
			for v:Vector3 in [step,Vector3(step.x,0,0),Vector3(0,0,step.z)]:
				if v.length_squared()<.000001: continue
				var to:=constrain_move(old,old+v)
				if to.distance_squared_to(old)>.000001 and YardChase.clear_sweep(map_boxes,old,to):
					actor.position=to
					moved=true
					break
			if not moved: break
		return
	if waypoint.is_finite():
		super.step_around_cars(actor,(waypoint-actor.position).normalized(),distance,waypoint)
	else:
		super.step_around_cars(actor,heading,distance,goal)
