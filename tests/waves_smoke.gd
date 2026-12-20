extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func aim_at(g: Node3D, actor: Node3D) -> void:
	var d:Vector3=actor.position-g.player.position
	var r:=Vector2(d.x,d.z).length()
	if g.top_down:
		g.yaw=atan2(-d.x,-d.z)+asin(clampf(0.43/maxf(r,0.44),-0.99,0.99))
		g.move_camera()
		return
	g.yaw=atan2(-d.x,-d.z)+asin(clampf(0.92/r,-0.99,0.99))
	var depth:=sqrt(maxf(r*r-0.92*0.92,0.1))+2.92
	g.pitch=clampf((1.07+(actor.scale.y*0.94-2.48)*10.0/depth)/11.0,-0.27,0.26)
	g.move_camera()

func step_to_clear_car(g:Node3D)->bool:
	var at:=root.get_visible_rect().size*Vector2(0.22,0.64)
	var press:=InputEventScreenTouch.new()
	press.index=18
	press.position=at
	press.pressed=true
	root.push_input(press,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=18
	drag.position=at+Vector2(0,-75)
	root.push_input(drag,true)
	for step in range(105):
		g._process(1.0/60.0)
		if g.player.position.z<12.25:
			break
	press.pressed=false
	root.push_input(press,true)
	return g.player.position.z<12.25

func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_camera_mode(OS.get_cmdline_user_args().has("topdown"))
	await process_frame
	var ok:bool=g.wave==1 and g.wave_actors.size()==2 and not g.wave_cleared and not g.using_rifle
	g.player.position=Vector3(g.EXIT_X,0,g.EXIT_Z)
	g.process_wave(0.01)
	ok=ok and not g.changing_map
	g.player.position=Vector3(0,0,18.35)
	var first:Node3D=g.wave_actors[0]
	aim_at(g,first)
	g.fire()
	g.advance_shots(0.68)
	ok=ok and int(first.get_meta("hp"))==2 and g.pistol_ammo==11
	# Pick up the rifle through the actual game update, then return to the arena.
	g.player.position=Vector3(0,0,5.12)
	g._process(0.016)
	ok=ok and g.using_rifle and g.weapon_collected and not is_instance_valid(g.rifle_drop)
	g.player.position=Vector3(0,0,18.35)
	for round_number in range(1,4):
		if g.wave!=round_number:
			print("FAIL: round order",g.wave,round_number)
			quit(1)
			return
		if round_number==2:
			ok=ok and g.wave_actors[1].get_meta("kind")=="runner" and float(g.wave_actors[1].get_meta("speed"))>float(g.wave_actors[0].get_meta("speed"))
		if round_number==3:
			ok=ok and g.wave_actors[2].get_meta("kind")=="brute" and int(g.wave_actors[2].get_meta("hp"))==8 and g.wave_actors[2].scale.y>1.4
		var misses:=0
		var went_around:=false
		for i in range(110):
			if g.wave_actors.is_empty():
				if g.wave_queue.is_empty():
					break
				g.update_horde(3.0)
				continue
			var target:Node3D=g.wave_actors[0]
			var before_hp:int=target.get_meta("hp")
			aim_at(g,target)
			g.fire_cd=0.0
			g.fire()
			g.advance_shots(0.75)
			# Side reserves may enter behind cover. Advance their real pursuit
			# instead of repeating a stationary, obstructed shot indefinitely.
			# 1 s per miss: a car alarm (7 s) plus the corner route around
			# the car must be able to finish inside the shot budget.
			if g.wave_actors.has(target) and int(target.get_meta("hp"))==before_hp:
				misses+=1
				if g.top_down and round_number==3 and not went_around and misses>=3:
					went_around=step_to_clear_car(g)
					ok=ok and went_around
				elif not g.top_down and round_number==3 and not went_around and misses>=6:
					# Shoulder: a real player repositions instead of shooting
					# the car forever (each graze re-triggers its alarm and
					# parks the brute). Move to the clear west lane.
					g.player.position=Vector3(-7.6,0,19.2)
					went_around=true
				for step in range(60):
					g.process_wave(1.0/60.0)
			else:
				misses=0
		print("ROUND ",round_number," live=",g.wave_actors.size()," pistol=",g.pistol_ammo," rifle=",g.rifle_ammo)
		ok=ok and g.wave_actors.is_empty() and is_instance_valid(g.last_fallen)
		await create_timer(0.51).timeout
		ok=ok and not g.drops.is_empty() and g.last_fallen.rotation.x < -1.4
		if round_number<3:
			for i in range(145):
				g.process_wave(1.0/60.0)
	# No floating letters on objects (Angelo): gate opens green, text stays empty.
	ok=ok and g.wave_cleared and g.gate_message.text=="" and g.gate_message.modulate==Color("#86ffb4")
	if g.drops.is_empty():
		print("FAIL: no physical coin drop")
		quit(1)
		return
	var drop:Node3D=g.drops.back()
	var previous_money:int=g.money
	g.player.position=drop.position
	g.process_wave(0.01)
	ok=ok and g.money>previous_money
	var expected_cash:int=g.money
	var expected_pistol:int=g.pistol_ammo
	var expected_rifle:int=g.rifle_ammo
	g.player.position=Vector3(g.EXIT_X,0,g.EXIT_Z)
	g.process_wave(0.01)
	ok=ok and g.changing_map and g.stage_loader.visible
	if not is_instance_valid(g.stage_loader):
		print("FAIL: stage loader unavailable after wave test")
		quit(1)
		return
	var next:Node=await g.stage_loader.finished
	ok=ok and next.district==2 and next.money==expected_cash and next.pistol_ammo==expected_pistol and next.rifle_ammo==expected_rifle and next.wave_actors.size()==2
	print("PASS: waves, impacts, runner, brute, coins, locked gate and real district transition preserving player state" if ok else "FAIL: wave or exit integration")
	quit(0 if ok else 1)
