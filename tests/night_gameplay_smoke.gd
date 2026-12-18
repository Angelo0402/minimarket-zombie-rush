extends SceneTree

var g:Node3D
var result:Dictionary={}


func _initialize()->void:
	call_deferred("run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func use_arc()->void:
	var press:=InputEventKey.new()
	press.physical_keycode=KEY_E
	press.pressed=true
	root.push_input(press,true)
	var release:=press.duplicate() as InputEventKey
	release.pressed=false
	root.push_input(release,true)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await frames(4)
	var title:Node=current_scene
	result.title_has_only_campaign=not is_instance_valid(title.find_child("NightDistrictButton",true,false)) and title.play.text=="PLAY"
	# The complete D1–D9 cross-district run is separately proven by campaign_29_smoke.
	# Start this variant fixture in a rooftop scene and exhaust the real final wave.
	change_scene_to_file("res://levels/rooftop_relay.tscn")
	await frames(4)
	var roof:Node=current_scene
	roof.wave=3
	for actor:Node3D in roof.wave_actors.duplicate():
		actor.queue_free()
	roof.wave_actors.clear()
	roof.start_wave()
	while not roof.wave_queue.is_empty() or not roof.wave_actors.is_empty():
		for actor:Node3D in roof.wave_actors.duplicate():
			roof.hit_wave_enemy(actor,actor.position+Vector3.UP,99)
		roof.update_horde(2.9)
	roof.player.position=roof.exit_position()
	roof.process_wave(0.016)
	for i in range(400):
		if is_instance_valid(current_scene) and current_scene.get("district")==9:
			break
		await create_timer(0.007).timeout
	g=current_scene
	if not is_instance_valid(g) or g.get("district")!=9:
		print("NIGHT GAMEPLAY FAILURE: gate transition")
		quit(7)
		return
	result.title_and_phase=g.night_district and g.night_combat!=null and g.district==9
	result.checkpoint_exists=get_meta("run_checkpoint",{}).get("district")==9 and is_instance_valid(g.chest)
	result.ten_at_start=g.wave_actors.size()==10
	await frames(172)
	result.dense_bounded=g.wave_actors.size()==16 and g.wave_queue.size()==2
	result.default_loadout=not g.using_rifle and g.rifle_ammo==0 and g.pistol_ammo>0
	var selected:Array[Node3D]=[]
	for actor:Node3D in g.wave_actors:
		if actor.get_meta("kind")=="walker" and selected.size()<3:
			selected.append(actor)
	for actor:Node3D in g.wave_actors:
		if not selected.has(actor):
			actor.position=Vector3(6.6,0,-6.0)
	for i in range(selected.size()):
		selected[i].position=Vector3(0.0,0.0,11.9-float(i)*1.7)
	g.yaw=0.0
	var before:int=g.night_combat.charge
	var shield:=AABB(Vector3(-1,0,12.7),Vector3(2,2.1,0.32))
	g.map_boxes.append(shield)
	use_arc()
	result.unspent_behind_wall=g.night_combat.last_arc_hits==0 and g.night_combat.charge==before and g.night_combat.score==0
	g.map_boxes.erase(shield)
	use_arc()
	result.arc_chain_3=g.night_combat.last_arc_hits==3 and g.enemies_downed==3 and g.night_combat.score==600
	result.streak_live=g.night_combat.combo==3 and g.night_combat.peak_combo==3 and g.night_combat.combo_left>0.0
	result.charge_spent_then_recovered=g.night_combat.charge==before
	await frames(43)
	result.real_body_coins=is_instance_valid(g.last_fallen) and g.drops.size()>=3
	if not g.drops.is_empty():
		g.player.position=g.drops[0].position-Vector3.UP*g.drops[0].position.y
	await frames(5)
	result.actual_coin_pickup=g.money>=10
	await frames(225)
	result.timed_expiration=g.night_combat.combo==0 and g.night_combat.combo_left<=0 and g.night_combat.peak_combo==3
	var prior:Dictionary=get_meta("run_checkpoint",{}).duplicate(true)
	g.restart_run()
	await frames(9)
	g=current_scene
	result.clean_retry=g.night_district and not paused and g.night_combat.combo==0 and g.money==int(prior.get("money",0)) and g.night_combat.score==0 and get_meta("run_checkpoint")==prior
	var arc_button:Button=g.night_hud.arc_button
	var arc_point:=arc_button.get_global_rect().get_center()
	var arc_victim:Node3D=g.wave_actors[0]
	# Keep the GUI check to one target so a legitimate three-kill charge
	# refund from the new denser formation cannot mask the button spend.
	for actor:Node3D in g.wave_actors:
		if actor!=arc_victim:
			actor.position=Vector3(6.6,0,-6.0)
	arc_victim.position=Vector3(0.0,0.0,12.1)
	g.yaw=0.0
	for pressed:bool in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=arc_point
		click.global_position=arc_point
		click.pressed=pressed
		root.push_input(click,true)
	result.real_arc_gui=g.night_hud.pointer_blocks(arc_point) and g.night_combat.last_arc_hits>0 and g.night_combat.charge<3 and not g.shoot_mouse
	g.pause_panel.toggle_pause()
	result.normal_pause=paused and not is_instance_valid(g.pause_panel.find_child("NightRetry",true,false)) and not is_instance_valid(g.pause_panel.find_child("NightTitle",true,false))
	g.pause_panel.toggle_pause()
	print("NIGHT GAMEPLAY ",result)
	quit(0 if not result.values().has(false) else 7)
