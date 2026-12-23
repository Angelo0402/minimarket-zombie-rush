extends "res://tests/market_block_smoke.gd"
## The initial staging is on the old street. No positioning shortcuts during travel.
var issues:Array[String]=[]
func check(ok:bool,why:String)->void:
	if not ok:issues.append(why)

func trace(x:float,z1:float,z2:float)->bool:
	return int(g.nearest_contact(Vector3(x,1,z1),Vector3(x,1,z2),true).kind)!=0

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	g.player.position=Vector3(0,0,157)
	g.yaw=0.
	g.horde_delay=999.
	var state:=[g,g.player,g.night_hud,g.wave,g.health,g.money,g.pistol_ammo,g.grenades]
	var queue:Array=g.wave_queue.duplicate()
	check(not trace(0,162,166) and trace(-6,162,166) and trace(6,162,166),"north opening/shoulders")
	check(walk(Vector2(0,193),1400),"continuous forward joystick")
	check(g.tower_floor_id()==1 and g.wave_queue==queue,"sector or queue changed")
	check(not walk(Vector2(0,201),320) and g.player.position.z>194. and g.player.position.z<199.1,"far wall")
	check(g.has_node("OpenWorldFrozenDepot") and g.find_child("DepotApproachSign",true,false)!=null,"original depot/approach absent")
	check(not walk(Vector2(10,197),350) and g.player.position.x>2. and g.player.position.x<7.46,"depot side boundary")
	check(walk(Vector2(0,197),450),"return from side boundary")
	check(walk(Vector2(0,190),400),"walk back inside depot")
	for a:Node3D in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.assign(["runner"])
	g.horde_delay=0.
	for i in 8:
		g.update_horde(1.)
		if not g.wave_actors.is_empty():break
	if g.wave_actors.size()==1:
		var enemy:Node3D=g.wave_actors[0]
		var p:=enemy.position
		var d:=p.distance_to(g.player.position)
		check(p.z>164. and d>=5.99 and d<=24.01,"nonlocal spawn "+str(p))
		var prev:=p
		var largest_step:=0.
		var crossed_cover:=false
		for f in 210:
			g.process_wave(1./60.)
			var now:=enemy.position
			largest_step=maxf(largest_step,prev.distance_to(now))
			if prev.distance_to(now)>.001 and int(g.nearest_contact(prev+Vector3.UP,now+Vector3.UP,true).kind)!=0:crossed_cover=true
			prev=now
			if now.distance_to(g.player.position)<d-1.:break
		check(enemy.position.distance_to(g.player.position)<d-.5 and largest_step<.30 and not crossed_cover,"pursuit jumped or passed solid")
		print("DEPOT enemy=",p," initial distance=",d," max_step=",largest_step)
		enemy.set_meta("swing",999.)
	else:check(false,"no local reinforcement")
	g.horde_delay=999.
	check(walk(Vector2(0,157),1400),"continuous return joystick")
	check([current_scene,g.player,g.night_hud,g.wave,g.health,g.money,g.pistol_ammo,g.grenades]==state,"return lost state")
	print("FROZEN DEPOT: return=",g.player.position," failures=",issues)
	quit(0 if issues.is_empty() else 1)
