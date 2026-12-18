extends SceneTree
const Boss = preload("res://levels/rooftop_boss.gd")

func _initialize()->void:
	call_deferred("run")

func finger(i:int, at:Vector2, pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=i
	e.position=at
	e.pressed=pressed
	root.push_input(e,true)

func drag(i:int, at:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=i
	e.position=at
	root.push_input(e,true)

func run()->void:
	var g:Node=(load("res://levels/rooftop_relay.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	await process_frame
	var results:Dictionary={}
	results["normal_openers_untouched"]=g.wave==1 and g.wave_actors.size()==2 and not is_instance_valid(g.roof_boss)
	# Reach the third wave using normal horde progression, without changing quota/counters.
	for wave in [1,2]:
		var count:=0
		while g.wave==wave and count<100:
			for actor in g.wave_actors.duplicate():
				g.hit_wave_enemy(actor,actor.position+Vector3.UP,100)
			g.process_wave(2.40)
			count+=1
		if g.wave==wave:
			print("ROOFTOP fixture failed to advance wave ", wave)
			quit(1)
			return
	var boss:Node3D
	var extras:=0
	var bosses:=0
	for actor in g.wave_actors:
		if actor.get_meta("roof_boss",false):
			boss=actor
			bosses+=1
		else:
			extras+=1
			actor.set_meta("speed",0.0)
			actor.position+=Vector3(0,0,-12)
	if boss==null:
		print("ROOFTOP fixture missing boss")
		quit(1)
		return
	var ui:Control=g.roof_boss
	await process_frame
	results["one_boss_two_opening_adds_and_original_total"]=bosses==1 and extras==2 and g.wave_actors.size()+g.wave_queue.size()==11 and g.enemies_downed==16
	results["boss_big_with_actual_hp_bar"]=is_equal_approx(boss.scale.x,Boss.SCALE) and boss.get_meta("hp")==Boss.HP and ui.hp==Boss.HP and ui.visible and ui.get_global_rect().has_area()
	g.set_camera_mode(true)
	g.player.position=boss.position+Vector3(0,0,Boss.TRIGGER_REACH-0.05)
	boss.set_meta("swing",0.0)
	var baseline:int=g.health
	g.process_wave(0.016)
	var fixed:Vector3=ui.center
	results["warns_before_damage"]=ui.marker.visible and fixed.is_equal_approx(boss.position) and g.health==baseline
	# A held left-thumb input, while the swing winds up, gets outside the danger circle.
	var pad:=root.get_visible_rect().size*Vector2(0.20,0.55)
	finger(3,pad,true)
	drag(3,pad+Vector2(0,86))
	for i in 45:
		g._process(1.0/60.0)
	finger(3,pad,false)
	results["touch_dodge_avoids_aoe"]=g.player.position.distance_to(fixed)>Boss.RADIUS and g.health==baseline and not ui.marker.visible
	g.process_wave(0.65)
	# A normal player standing inside at the actual landing beat is hit once, not every frame.
	g.player.position=boss.position+Vector3(0,0,Boss.TRIGGER_REACH-0.05)
	boss.set_meta("swing",0.0)
	g.process_wave(0.016)
	var before_hit:bool=ui.marker.visible and g.health==baseline
	for i in 52:
		g._process(1.0/60.0)
	results["standing_in_circle_takes_single_hit"]=before_hit and g.health==baseline-Boss.DAMAGE and not ui.marker.visible
	# Fire at the original damage target via real production screen input/projectile.
	g.player.position=boss.position+Vector3(-0.43,0,3.6)
	g.yaw=0.0
	g.fire_cd=0.0
	g.move_camera()
	var fire:Vector2=g.fire_button_center()
	finger(9,fire,true)
	finger(9,fire,false)
	g.advance_shots(0.36)
	results["real_projectile_changes_same_hp_and_visual_bar"]=boss.get_meta("hp")==Boss.HP-1 and ui.hp==Boss.HP-1
	# Confirm death always removes the active indicator and uses normal reward/fall.
	ui.begin(boss.position)
	g.hit_wave_enemy(boss,boss.position+Vector3.UP,50)
	await create_timer(0.56).timeout
	results["death_cleans_indicator_and_runs_brute_fall"]=not ui.visible and not ui.marker.visible and boss.rotation.x < -1.4 and not g.wave_actors.has(boss)
	results["boss_drops_standard_reward"]=g.drops.any(func(coin:Node3D)->bool:
		return coin.position.distance_to(boss.position)<1.0 and coin.get_meta("value",0)==25
	)
	g.queue_free()
	await process_frame
	await process_frame
	print("ROOFTOP BOSS ",results)
	quit(1 if false in results.values() else 0)
