extends SceneTree
## Bloque5 smoke: mystery crate / perk sodas / electric trap loop.
func _initialize()->void:
	call_deferred("run")
func labels_empty(n:Node)->bool:
	for c in n.find_children("*","Label3D",true,false):
		if (c as Label3D).text.strip_edges()!="":
			return false
	return true
func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	for i in range(180):
		await process_frame
		if is_instance_valid(g.get("market_loop")):
			break
	var loop:Node=g.market_loop
	var checks:={}
	checks["loop_exists"]=is_instance_valid(loop)
	if not checks["loop_exists"]:
		print("MARKET_LOOP ",checks," FAIL"); quit(1); return
	g.intro_playing=false
	checks["no_letters"]=labels_empty(loop)
	# crate: no money no roll
	g.player.position=loop.crate.position+Vector3(0,0,1.4)
	g.money=10
	loop.interact_nearest()
	checks["crate_no_money"]=g.money==10 and loop.crate_state=="idle"
	# crate: pay, roll, take forced sniper
	g.money=100
	loop.forced_roll="sniper"
	loop.interact_nearest()
	checks["crate_paid"]=g.money==60 and loop.crate_state=="rolling"
	for i in range(600):
		await process_frame
		if loop.crate_state=="ready":
			break
	checks["crate_ready"]=loop.crate_state=="ready" and loop.crate_result=="sniper" and loop.crate_beam.visible
	loop.interact_nearest()
	checks["crate_grant"]=g.upgrades.has("sniper") and g.special_weapon=="sniper" and int(g.special_ammo.get("sniper",0))==5 and loop.crate_state=="idle"
	# owned roll refills, never dead
	g.special_ammo["sniper"]=1
	loop.forced_roll="sniper"
	loop.interact_nearest()
	for i in range(600):
		await process_frame
		if loop.crate_state=="ready":
			break
	loop.interact_nearest()
	checks["crate_owned_refill"]=int(g.special_ammo.get("sniper",0))==5 and g.money==20
	# dud: half refund + relocates
	var spot0:Vector3=loop.crate.position
	g.money=40
	loop.forced_roll="dud"
	loop.interact_nearest()
	for i in range(600):
		await process_frame
		if loop.crate_state=="idle":
			break
	checks["crate_dud"]=g.money==20 and loop.crate.position!=spot0
	# perks: vital raises cap + heals, buy once
	g.player.position=loop.machines["vital"].position+Vector3(0,0,1.4)
	g.health=80
	g.money=50
	loop.interact_nearest()
	checks["vital"]=g.perks.has("vital") and g.max_health()==150 and g.health==130 and g.money==0
	g.money=50
	loop.interact_nearest()
	checks["perk_buy_once"]=g.money==50
	# swift + deadeye effects
	g.player.position=loop.machines["swift"].position+Vector3(0,0,1.4)
	var spd0:float=g.movement_speed()
	g.money=40
	loop.interact_nearest()
	checks["swift"]=g.perks.has("swift") and g.movement_speed()>spd0
	g.player.position=loop.machines["deadeye"].position+Vector3(0,0,1.4)
	g.money=50
	loop.interact_nearest()
	checks["deadeye_owned"]=g.perks.has("deadeye")
	# trap: pay, zombie in door zone takes damage, cooldown after
	g.player.position=loop.trap_switch.position+Vector3(0,0,1.2)
	g.money=30
	loop.interact_nearest()
	checks["trap_on"]=g.money==0 and loop.trap_left>0.0 and loop.trap_arcs.visible
	var actors_before:int=g.wave_actors.size()
	if actors_before>0:
		var z:Node3D=g.wave_actors[0]
		z.position=Vector3(0,0,9.03)
		var hp0:int=int(z.get_meta("hp"))
		await create_timer(1.3).timeout
		checks["trap_damages_zombie"]=not is_instance_valid(z) or int(z.get_meta("hp"))<hp0 or g.wave_actors.size()<actors_before
	else:
		checks["trap_damages_zombie"]=false
	loop.trap_left=0.01
	await create_timer(0.3).timeout
	checks["trap_cooldown"]=loop.trap_cooldown_left>0.0 and not loop.trap_arcs.visible
	var ok:=true
	for k in checks:
		ok=ok and bool(checks[k])
	print("MARKET_LOOP ",checks," PASS" if ok else " FAIL")
	quit(0 if ok else 1)
