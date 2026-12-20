extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func finger(i: int, at: Vector2, active: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = i
	event.position = at
	event.pressed = active
	root.push_input(event,true)

func drag(i: int, at: Vector2, motion:=Vector2.ZERO) -> void:
	var event := InputEventScreenDrag.new()
	event.index = i
	event.position = at
	event.relative = motion
	root.push_input(event,true)

func run() -> void:
	var g: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	await process_frame
	var checks := {}
	var v := root.get_visible_rect().size
	var pad := v * Vector2(0.29, 0.55)
	var migrate_from: Vector3 = g.player.position
	# Walk through the existing entrance using real screen events, not a teleport.
	g.set_camera_mode(false)
	g.yaw = 0
	g.player.position = Vector3(0,0,10.2)
	migrate_from = g.player.position
	finger(8, pad, true)
	drag(8,pad-Vector2(0,95))
	for i in 80:
		g._process(0.012)
	finger(8,pad,false)
	checks["touch_enters_door"] = migrate_from.z > g.DOOR_Z and g.player.position.z < 7.75
	g.horde_delay = 0.0
	var queued: int = g.wave_queue.size()
	g.update_horde(0.01)
	checks["same_wave_reinforcement_inside"] = (
		g.wave_actors.back().position.z < 7.75 and
		g.wave_queue.size() == queued-1 and g.wave_actors.size() <= g.HORDE_CAP and g.wave == 1
	)
	var spawned: Node3D = g.wave_actors.back()
	var approach: float = spawned.position.distance_to(g.player.position)
	for i in 30:
		g._process(0.016)
	checks["aisle_zombie_approaches"] = spawned.position.distance_to(g.player.position) < approach-0.14
	var fire_shoulder: Vector2 = g.fire_button_center()
	var aim0: float = g.yaw
	var reserve: int = g.ammo
	var place: Vector3 = g.player.position
	g.fire_cd = 0.0
	finger(7,pad,true)
	drag(7,pad-Vector2(0,82))
	finger(9,fire_shoulder,true)
	drag(9,fire_shoulder+Vector2(24,0),Vector2(24,0))
	g._process(0.02)
	checks["left_move_and_right_thumb_aims_while_firing"] = (
		g.touch_id == 7 and g.look_id < 0 and g.shoot_touch == 9 and g.ammo == reserve-1 and
		place.distance_to(g.player.position)>0.02 and not is_equal_approx(g.yaw,aim0)
	)
	finger(7,pad,false)
	finger(9,fire_shoulder,false)
	for pending in g.shots_in_flight:
		pending.node.queue_free()
	g.shots_in_flight.clear()
	var stack: RefCounted = g.minimarket_slice
	var start := Vector3(stack.STACK_CENTER.x, 0, stack.STACK_CENTER.z+1.35)
	var through := Vector3(start.x, 0, stack.STACK_CENTER.z-1.35)
	checks["stack_blocks_route_before"] = g.constrain_move(start,through).distance_to(start)<0.01
	checks["both_walkable_side_lanes"] = (
		g.constrain_move(start+Vector3(1.3,0,0),through+Vector3(1.3,0,0)).distance_to(through+Vector3(1.3,0,0))<0.01 and
		g.constrain_move(start-Vector3(1.3,0,0),through-Vector3(1.3,0,0)).distance_to(through-Vector3(1.3,0,0))<0.01
	)
	# Isolate the interior target, without replacing projectile or movement code.
	for actor in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.set_camera_mode(true)
	g.player.position = start-Vector3(0.43,0,0)
	g.yaw = 0
	g.equip(false)
	g.move_camera()
	var fire_button: Vector2 = g.fire_button_center()
	g.fire_cd = 0.0
	finger(9,fire_button,true)
	finger(9,fire_button,false)
	g.advance_shots(0.25)
	checks["first_projectile_cracks_stack"] = stack.hp==1 and g.constrain_move(start,through).distance_to(start)<0.01
	g.fire_cd = 0.0
	finger(9,fire_button,true)
	finger(9,fire_button,false)
	g.advance_shots(0.25)
	checks["second_shot_opens_walkable_shortcut"] = (
		stack.hp == 0 and not g.map_boxes.has(stack.VOLUME) and
		g.constrain_move(start,through).distance_to(through)<0.01
	)
	checks["perimeter_still_blocks"] = g.constrain_move(Vector3(3,0,10),Vector3(3,0,8)).z > g.DOOR_Z
	g.spawn_wave_actor("runner", Vector3(start.x,0,-0.85), 0)
	var actor: Node3D = g.wave_actors[0]
	actor.set_meta("speed", 0.0)
	finger(7,pad,true)
	drag(7,pad-Vector2(0,82))
	var old_z: float = g.player.position.z
	var ammo: int = g.ammo
	g.fire_cd = 0.0
	finger(9,fire_button,true)
	g._process(0.016)
	finger(9,fire_button,false)
	g.advance_shots(0.45)
	checks["touch_movement_and_fire_same_frame_real_hit"] = (
		g.touch_id == 7 and g.player.position.z < old_z-0.02 and g.ammo == ammo-1 and actor.get_meta("hp") == 1
	)
	finger(7,pad,false)
	g.fire_cd = 0.0
	finger(9,fire_button,true)
	finger(9,fire_button,false)
	g.advance_shots(0.45)
	await create_timer(0.55).timeout
	checks["real_second_hit_defeat_fall_and_coin"] = (
		g.last_fallen == actor and actor.rotation.x < -1.4 and g.drops.size() == 1 and g.enemies_downed == 1
	)
	if not g.drops.is_empty():
		var before: int = g.money
		var coin: Node3D = g.drops[0]
		g.player.position = Vector3(coin.position.x,0,coin.position.z)
		g._process(0.016)
		checks["coin_collects"] = g.money==before+10 and g.drops.is_empty()
	else:
		checks["coin_collects"] = false
	g.queue_free()
	await process_frame
	await process_frame
	print("MINIMARKET SLICE ", checks)
	quit(1 if false in checks.values() else 0)
