extends SceneTree
var g:Node3D
var checks:Dictionary={}
func _initialize()->void:call_deferred("run")
func native_shoot()->void:
	g.fire_cd=0.
	for down:bool in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=8;e.position=g.fire_button_center();e.pressed=down
		root.push_input(e,true)
func resolve()->void:
	for i in range(32):g.advance_shots(1./60.)
func xp(k:String)->Dictionary:
	return g.arcade_weapon_xp.status(k)
func foe()->Node3D:
	g.spawn_wave_actor("walker",Vector3(.43,0,13),0)
	return g.wave_actors.back()
func run()->void:
	root.size=Vector2i(1560,720)
	seed(515151)
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	g.set_camera_mode(true)
	g.player.position=Vector3(0,0,15)
	g.yaw=0
	g.move_camera()
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.map_boxes.clear()
	g.cars.clear()
	var a:=foe()
	a.set_meta("hp",2)
	var block:=AABB(Vector3(-1,0,14.63),Vector3(2,2,.08))
	g.map_boxes.append(block)
	var start:int=g.blood_hits
	var pistol_ammo:int=g.pistol_ammo
	native_shoot()
	resolve()
	checks.real_blocked_shot=xp("pistol").xp==0 and g.night_combat.score==0 and g.blood_hits==start and int(a.get_meta("hp"))==2 and g.pistol_ammo==pistol_ammo-1
	g.map_boxes.erase(block)
	native_shoot()
	resolve()
	checks.damage_without_fake_xp=xp("pistol").xp==0 and g.night_combat.score==0 and g.blood_hits==start+1 and int(a.get_meta("hp"))==1
	native_shoot()
	g.weapon_collected=true
	g.rifle_ammo=8
	g.equip(true)
	resolve()
	checks.source_snapshot_awards_once=xp("pistol").xp==1 and xp("rifle").xp==0 and g.night_combat.kills==1
	g.hit_wave_enemy(a,a.position+Vector3.UP,9)
	checks.dead_cannot_score_or_award_twice=xp("pistol").xp==1 and g.night_combat.kills==1
	g.equip(false)
	for i in range(2):
		a=foe()
		a.set_meta("hp",1)
		native_shoot()
		resolve()
	checks.three_actual_kills_levels_weapon=xp("pistol").level==2 and xp("pistol").xp==0 and xp("rifle").level==1 and g.night_combat.kills==3
	var before:Dictionary=xp("pistol")
	native_shoot()
	resolve()
	checks.empty_path_no_xp=xp("pistol")==before and g.night_combat.kills==3
	await create_timer(.65).timeout
	checks.earned_drops_only=g.drops.size()==3 and g.blood_hits==start+4
	g.refresh()
	var feedback:Node3D=g.arcade_feedback
	checks.live_xp_hud=g.night_hud.xp_status.get("level",0)==2 and g.night_hud.is_visible()
	checks.earned_persistent_stains=feedback.retained_stains==3 and feedback.stains.visible_instance_count==21
	checks.score_real_not_coins_before_pickup=feedback.score_gain>0 and feedback.money_gain==0 and g.money==0
	g.player.position=Vector3(.43,0,13)
	g._process(1./60.)
	checks.coins_display_only_after_collection=feedback.money_gain==30 and g.money==30 and g.drops.is_empty()
	for j in range(160):
		feedback.stain(Vector3(float(j%8),0,float(j%16)))
	checks.finite_cosmetic_pool=feedback.retained_stains==96 and feedback.stains.instance_count==672 and feedback.stains.visible_instance_count==672 and feedback.spray.instance_count==48
	print("NATIVE_XP ",JSON.stringify(checks)," pistol=",xp("pistol")," rifle=",xp("rifle"))
	quit(1 if checks.values().has(false) else 0)
