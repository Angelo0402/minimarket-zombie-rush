extends SceneTree

func _initialize()->void: call_deferred("run")

func reset(g:Node3D)->void:
	for actor:Node3D in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.0
	g.health=100

func walker(g:Node3D,at:Vector3)->Node3D:
	g.spawn_wave_actor("walker",at,0)
	var a:Node3D=g.wave_actors.back()
	a.set_meta("swing",0.0)
	return a

func run()->void:
	change_scene_to_file("res://levels/service_lot.tscn")
	await scene_changed
	await process_frame
	var g:Node3D=current_scene
	g.set_process(false)
	g.intro_playing=false
	var check:Dictionary={}
	reset(g)
	g.player.position=Vector3(0,0,15.7)
	var wall:Node3D=g.box(g,Vector3(0,0.80,13.28),Vector3(3.2,1.6,0.54),g.mat(Color.DARK_ORANGE))
	var block:AABB=g.map_boxes.back()
	var a:=walker(g,Vector3(0,0,11.3))
	var kept_out:=true
	var turned:=false
	var reached:=false
	for frame in range(540):
		g.process_wave(1.0/60.0)
		kept_out=kept_out and not block.grow(0.15).has_point(a.position+Vector3.UP*0.7)
		turned=turned or a.has_meta(&"cover_turn")
		if g.health<100:
			reached=true
			break
	check["native_wave_chaser_takes_corner_route"]=turned and reached
	check["never_traverses_solid_cover"]=kept_out
	print("ENEMY ROUTE at ",a.position," dealt_damage=",reached)
	reset(g)
	g.player.position=Vector3(0,0,13.7)
	a=walker(g,Vector3(0,0,12.85))
	g.process_wave(1.0/60.0)
	check["cover_prevents_windup"]=float(a.get_meta("attack"))<0.0 and g.health==100
	reset(g)
	g.player.position=Vector3(0,0,13.7)
	a=walker(g,Vector3(0,0,12.85))
	g.map_boxes.erase(block)
	wall.hide()
	g.process_wave(1.0/60.0)
	check["unobstructed_enemy_can_windup"]=float(a.get_meta("attack"))>=0.0
	wall.show()
	g.map_boxes.append(block)
	for frame in range(75):
		g.process_wave(1.0/60.0)
	check["moving_cover_cancels_landed_hit"]=g.health==100
	reset(g)
	g.map_boxes.erase(block)
	wall.hide()
	g.box(g,Vector3(0,0.80,13.40),Vector3(14.5,1.6,0.05),g.mat(Color.SADDLE_BROWN))
	a=walker(g,Vector3(0,0,12.70))
	g.step_around_cars(a,Vector3.BACK,16.0)
	check["long_frame_cannot_tunnel"]=a.position.z<(g.map_boxes.back() as AABB).position.z
	reset(g)
	a=walker(g,Vector3(5.6,0,14.4))
	g.step_around_cars(a,Vector3.RIGHT,18.0)
	check["existing_zone_bounds_preserved"]=a.position.x<=7.3
	# Regression (bloque4): brute pressed on the west flank of the street car
	# must take a corner around it, not oscillate against the flank forever.
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)
	g.intro_playing=false
	reset(g)
	g.player.position=Vector3(0,0,18.35)
	g.spawn_wave_actor("brute",Vector3(-6.931849,0,15.50347),0)
	a=g.wave_actors.back()
	a.set_meta("swing",0.0)
	var car_block:AABB=g.cars[0].volume
	var car_kept_out:=true
	var car_reached:=false
	for frame in range(1800):
		g.process_wave(1.0/60.0)
		car_kept_out=car_kept_out and not car_block.grow(0.15).has_point(a.position+Vector3.UP*0.7)
		if g.health<100 or a.position.distance_to(g.player.position)<1.6:
			car_reached=true
			break
	check["car_flank_chaser_takes_corner_route"]=car_reached
	check["never_traverses_car"]=car_kept_out
	print("CAR ROUTE at ",a.position," dealt_damage=",g.health<100)
	print("ENEMY_COVER_QA ",JSON.stringify(check))
	quit(1 if check.values().has(false) else 0)
