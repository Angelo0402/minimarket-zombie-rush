extends SceneTree
const DT:=1.0/60.0
var g:Node3D
var checks:Dictionary={}

func _initialize()->void: call_deferred("run")

func night()->void:
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)

func clear_actors()->void:
	for a:Node3D in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.wave_cleared=false
	g.health=100

func damage_case(hz:int,shielded:bool)->bool:
	clear_actors()
	g.player.position=Vector3(0,0,14)
	g.spawn_wave_actor("brute",Vector3(0,0,13.30),0)
	var a:Node3D=g.wave_actors.back()
	g.night_combat.equip_elite(g,a)
	a.set_meta("swing",0.0)
	var dt:=1.0/float(hz)
	g.process_wave(dt)
	var windup:bool=a.get_meta("combat_pose","")=="windup"
	var obstacle:=AABB(Vector3(-0.40,0,13.62),Vector3(0.80,1.50,0.09))
	if shielded: g.map_boxes.append(obstacle)
	var contacts:=0
	var hit_at:=0.0
	var prev:=100
	for i in range(180):
		g.process_wave(dt)
		if g.health<prev:
			contacts+=1
			prev=g.health
			hit_at=(i+1)*dt
		if float(a.get_meta("attack"))<0.0: break
	if shielded: g.map_boxes.erase(obstacle)
	return windup and ((contacts==0 and g.health==100) if shielded else (contacts==1 and g.health==64 and hit_at>=0.743 and hit_at<=0.744+dt+0.001))

func run()->void:
	await night()
	var night_state:Node3D=g.night_combat
	checks["ordinary_openers_unchanged"]=g.wave_actors.size()==10 and night_state.released==10
	var wall:=AABB(Vector3(-20,0,-20),Vector3(40,3,50))
	var budget:int=g.wave_queue.size()
	g.map_boxes.append(wall)
	checks["no_safe_spawn_cannot_consume_ordinal"]=not night_state.release_one(g) and night_state.released==10 and g.wave_queue.size()==budget
	g.map_boxes.erase(wall)
	var elite_order:Array[int]=[]
	var ordinary:Array[int]=[]
	var all_actors:Dictionary={}
	var elite_profile:=true
	var peak:=0
	for i in range(10000):
		g._process(DT)
		if g.resetting_run or g.wave_cleared: break
		peak=maxi(peak,g.wave_actors.size())
		for a:Node3D in g.wave_actors:
			var ordinal:int=a.get_meta(&"night_spawn_ordinal",0)
			if ordinal<=0 or all_actors.has(ordinal): continue
			all_actors[ordinal]=true
			if a.get_meta(&"night_elite",false):
				elite_order.append(ordinal)
				elite_profile=elite_profile and a.get_meta("hp")==9 and a.get_meta("kind")=="brute" and a.has_node("EliteBadge") and a.scale.x>1.54 and a.scale.x<1.93 and not a.get_meta("roof_boss",false)
			else:
				ordinary.append(ordinal)
				var hp:int={"walker":3,"runner":2,"brute":8}[a.get_meta("kind")]
				elite_profile=elite_profile and a.get_meta("hp")==hp
		if i%13==12:
			for a:Node3D in g.wave_actors.duplicate():
				g.hit_wave_enemy(a,a.position+Vector3.UP*0.9,40)
		if i%60==0: await process_frame
	checks["exact_actual_release_ordinals"]=elite_order==[20,40,60] and ordinary.size()==69 and all_actors.size()==72
	checks["run_keeps_72_and_cap_16"]=g.wave_cleared and g.wave==3 and g.enemies_downed==72 and peak<=16 and night_state.released==72
	checks["only_elites_have_scaled_hp_and_badge"]=elite_profile
	print("NIGHT ELITES ",elite_order," peak=",peak," released=",night_state.released)

	await night()
	for hz in [30,60,120]:
		checks["native_contact_%d_hz"%hz]=damage_case(hz,false)
		checks["cover_blocks_contact_%d_hz"%hz]=damage_case(hz,true)
	clear_actors()
	g.player.position=Vector3(0,0,14)
	var loc:=Vector3(2.8,0,13.3)
	g.spawn_wave_actor("brute",loc,0)
	var elite:Node3D=g.wave_actors.back()
	g.night_combat.equip_elite(g,elite)
	g.hit_wave_enemy(elite,loc+Vector3.UP,8)
	checks["survives_8_hp"]=elite.get_meta("hp")==1 and g.wave_actors.has(elite)
	g.hit_wave_enemy(elite,loc+Vector3.UP,1)
	var scored:int=g.night_combat.kills
	g.hit_wave_enemy(elite,loc+Vector3.UP,1)
	await create_timer(0.62).timeout
	var drops:Array=g.drops
	var token:Node3D=drops[0] if drops.size()==1 else null
	checks["single_40_coin_and_combo"]=is_instance_valid(token) and token.get_meta("value")==40 and scored==1 and g.night_combat.kills==1 and g.night_combat.score==400 and not elite.get_node("EliteBadge").visible
	g.set_process(true)
	g.wave_delay=-1.0
	g.player.position=loc
	var before:int=g.money
	await process_frame
	await process_frame
	checks["coin_is_collectible_once"]=g.money==before+40 and g.drops.is_empty()
	g.set_process(false)

	# Prior checkpoint remains authoritative; later elite/normal loot is lost on death.
	g.money=45
	g.rifle_ammo=3
	g.save_checkpoint(true)
	g.money=85
	g.rifle_ammo=1
	g.restart_run()
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)
	checks["retry_discards_unsaved_loot"]=g.money==45 and g.rifle_ammo==3 and g.health==100
	checks["retry_resets_spawns"]=g.night_combat.released==10 and g.night_combat.kills==0 and g.drops.is_empty()

	# Whole engine paused, not manually ticked: reinforce timer and timeline freeze.
	g.set_process(true)
	var released:int=g.night_combat.released
	var horde_budget:float=g.horde_delay
	paused=true
	await create_timer(0.22,true).timeout
	checks["paused_scheduler_freezes"]=g.night_combat.released==released and is_equal_approx(g.horde_delay,horde_budget)
	paused=false

	change_scene_to_file("res://main.tscn")
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)
	g.money=95
	g.pistol_ammo=3
	g.rifle_ammo=8
	g.restart_run()
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)
	checks["pre_checkpoint_death_loses_all_unbanked_loot"]=g.district==1 and g.money==0 and g.pistol_ammo==g.PISTOL_CAPACITY and g.rifle_ammo==0

	print("NIGHT ELITE QA ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
