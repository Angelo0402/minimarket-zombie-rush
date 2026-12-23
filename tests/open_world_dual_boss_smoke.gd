extends "res://tests/open_world_endless_title_smoke.gd"
## Real Title -> Play director. Only the round counter, elapsed time, and damage are accelerated.
const VisibilityProbe := preload("res://levels/d1_spawn_visibility.gd")

func fail(reason:String)->void:
	push_error("DUAL BOSS: "+reason)
	quit(1)

func reward_at(where:Vector3)->int:
	var count:=0
	for d in g.drops:
		if is_instance_valid(d) and int(d.get_meta("value",0))==25 and Vector2(d.position.x-where.x,d.position.z-where.z).length()<.12: count+=1
	return count

func hit(a:Node3D,damage:int)->void:
	g.hit_wave_enemy(a,a.global_position+Vector3.UP,damage)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	var player:Node3D=g.player
	var hud:Node=g.night_hud
	if not await clear_round(): fail("R1"); return
	g.wave=9
	g.process_wave(g.wave_delay+.01)
	if g.wave!=10 or not await clear_round(): fail("R10"); return
	player.position=Vector3(0,0,101)
	g.camera.look_at_from_position(Vector3(0,2.5,101),Vector3(0,1,111),Vector3.UP)
	g.process_wave(g.wave_delay+.01)
	var q:Array=g.wave_queue.duplicate()
	g.start_wave()
	if g.wave!=11 or q!=g.wave_queue or q.count("street_boss")!=1 or q.count("street_custodian")!=1: fail("R11 reservation or repeat"); return
	var fore:Node3D
	var cust:Node3D
	for f in 600:
		g.update_horde(1./60.)
		for a in g.wave_actors:
			if a.get_meta("street_boss",false):
				if a.get_meta("custodian_boss",false): cust=a
				else: fore=a
		if fore!=null and cust!=null: break
	if fore==null or cust==null or fore==cust: fail("two independent street bosses did not enter"); return
	var sites:Array[Vector3]=[fore.get_meta("street_boss_spawn"),cust.get_meta("street_boss_spawn")]
	if sites[0].distance_to(sites[1])<3: fail("overlapping spawns"); return
	var cam:Camera3D=g.camera
	for site in sites:
		if not VisibilityProbe.hidden(cam,cam.get_frustum(),cam.global_position-cam.global_basis.z*3.,site,g.d1_opaque_spawn_cover,1.55,3.9): fail("visible boss spawn"); return
	for a in [fore,cust]:
		var is_new:bool=a==cust
		var rig:=a.get_meta("boss_rig",null) as Skeleton3D
		var path:String=a.get_meta("boss_model_path","")
		var expected:="res://art/zombies/custodian/custodian_v7.glb" if is_new else "res://art/zombies/vinish-brute.glb"
		if path!=expected or rig==null or rig.get_bone_count()!=(43 if is_new else 66) or a.get_meta("hp")!=28: fail("wrong art, skeleton or HP: "+path); return
	var ap:AnimationPlayer=cust.get_meta("boss_player")
	var clips:Dictionary=cust.get_meta("boss_clips")
	if clips.size()!=7: fail("seven approved clips missing"); return
	for key in clips:
		if not ap.has_animation(clips[key]): fail("missing "+str(key)); return
	var emerging:Node3D=cust.get_meta("boss_visual")
	if not cust.has_meta(&"d1_ground_elapsed") or cust.get_meta(&"boss_clip")!=&"GroundAscent" or emerging.position.y>=-.5: fail("missing sunk ground ascent"); return
	hit(cust,99)
	if cust.get_meta("hp")!=28: fail("early hit before ground exit"); return
	for i in 75:
		g.process_wave(1./60.)
		if not cust.has_meta(&"d1_ground_elapsed"): break
		if g.BossFire.planted(cust): fail("cast before ground exit"); return
	if cust.has_meta(&"d1_ground_elapsed") or absf(emerging.position.y)>.01: fail("entry failed to restore visual root"); return
	# Stage two clear lines in the real yard, and request each native cast together.
	var old_player:=player.position
	var old_fore:=fore.position
	var old_cust:=cust.position
	var old_delay:float=g.horde_delay
	player.position=Vector3(28,0,135)
	fore.position=Vector3(18,0,135)
	cust.position=Vector3(20,0,135)
	g.horde_delay=999.
	for a in [fore,cust]:
		g.BossFire.clear(a)
		a.set_meta(&"boss_fire_cooldown",0.)
		a.set_meta(&"attack",-1.)
	for i in 5:
		g.process_wave(1./60.)
		if g.BossFire.planted(fore) and g.BossFire.planted(cust): break
	if not fore.has_meta(&"boss_fire_fx") or not cust.has_meta(&"boss_fire_fx") or fore.get_meta(&"boss_fire_fx")==cust.get_meta(&"boss_fire_fx"): fail("independent charge effects"); return
	for i in 60:
		g.process_wave(1./60.)
		if fore.has_meta(&"boss_fire_ball") and cust.has_meta(&"boss_fire_ball"): break
	if not fore.has_meta(&"boss_fire_ball") or not cust.has_meta(&"boss_fire_ball") or fore.get_meta(&"boss_fire_ball")==cust.get_meta(&"boss_fire_ball"): fail("independent fireballs"); return
	g.BossFire.clear(cust)
	if not fore.has_meta(&"boss_fire_ball"): fail("clearing Custodian cleared Foreman's projectile"); return
	g.BossFire.clear(fore)
	player.position=old_player
	fore.position=old_fore
	cust.position=old_cust
	g.horde_delay=old_delay
	hit(cust,1)
	if cust.get_meta("hp")!=27 or fore.get_meta("hp")!=28: fail("shared damage"); return
	# Drain ordinary reinforcements while preserving both bosses; reset HP each tick for QA.
	for f in 16000:
		for a in g.wave_actors.duplicate():
			if a!=cust and a!=fore: hit(a,999)
		if g.wave_queue.is_empty() and g.wave_actors.size()==2: break
		g.health=100
		g.process_wave(1./60.)
		if f%45==0: await process_frame
	if g.wave_queue.size()!=0 or g.wave_actors.size()!=2 or g.wave_delay>0: fail("did not drain to two bosses"); return
	# Isolate payout locations from any remaining corpse callback and from each other.
	cust.position=Vector3(0,0,94.5)
	fore.position=Vector3(0,0,102.5)
	for i in 45: await process_frame
	var p0:=cust.position
	var p1:=fore.position
	var c0:=reward_at(p0)
	var c1:=reward_at(p1)
	var wallet:int=g.money
	var n0:int=g.enemies_downed
	var mount:Node3D=cust.get_meta("boss_visual")
	hit(cust,999)
	hit(cust,999)
	if g.enemies_downed!=n0+1 or g.wave_delay>0 or g.wave!=11 or not g.wave_actors.has(fore) or not mount.top_level: fail("first death, duplication or early clear"); return
	var basis:=mount.global_basis
	for i in 45: await process_frame
	if absf(cust.rotation.x)<.2 or not mount.global_basis.is_equal_approx(basis) or reward_at(p0)!=c0 or g.money!=wallet+25: fail("death pose inherited native tilt or wrong payout"); return
	hit(fore,999)
	hit(fore,999)
	if g.enemies_downed!=n0+2 or g.wave_delay<=0 or not g.wave_actors.is_empty(): fail("last death, payout count or intermission"); return
	g.process_wave(g.wave_delay+.01)
	for i in 430: await process_frame
	if is_instance_valid(cust) or is_instance_valid(fore) or is_instance_valid(mount) or reward_at(p1)!=c1 or g.money!=wallet+50: fail("cleanup or second payout"); return
	if g.wave!=12 or current_scene!=g or g.player!=player or g.night_hud!=hud or g.changing_map: fail("R12 continuity"); return
	print("DUAL BOSS PASS R10->11->12 sites=",sites," bones=66+43 clips=7 hp=28+28 independent_casts=true two_unique_25_direct_credits=true cleanup=true same_map_hud=true")
	quit(0)
