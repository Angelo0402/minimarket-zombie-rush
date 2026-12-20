extends SceneTree

func _initialize()->void:
	call_deferred("run")

func wait_level(number:int)->Node:
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district")==number:
			return current_scene
		await process_frame
	return null

func exhaust(g:Node)->void:
	# Isolate portal and checkpoint regression from horde scheduling.
	g.wave_queue.clear()
	g.wave=3
	for actor in g.wave_actors.duplicate():
		g.hit_wave_enemy(actor,actor.position+Vector3.UP,99)

func run()->void:
	var yard:Node=load("res://levels/service_lot.tscn").instantiate()
	root.add_child(yard)
	current_scene=yard
	await process_frame
	yard.set_process(false)
	yard.money=46
	yard.chest_rewards["pistol"]="Rare"
	yard.grenades=1
	exhaust(yard)
	var announced:bool=yard.gate_message.text.begins_with("FROZEN DEPOT")
	yard.player.position=yard.exit_position()
	yard.process_wave(0.016)
	var depot:Node=await wait_level(3)
	if not is_instance_valid(depot):
		quit(1)
		return
	depot.set_process(false)
	for i in range(4):
		await process_frame
	var heard_wind:=false
	for child in depot.get_children():
		if child is AudioStreamPlayer and child.stream and str(child.get_meta("ambient_source","")).ends_with("depot_wind.wav"):
			heard_wind=true
	var snow:=false
	for child in depot.get_children():
		if child is CPUParticles3D:
			snow=true
	var depot_ok:bool=depot.money==46 and depot.grenades==1 and depot.active_weapon_rarity()=="Rare" and is_instance_valid(depot.chest) and snow and heard_wind
	exhaust(depot)
	announced=announced and depot.gate_message.text.begins_with("BOILER TUNNELS")
	depot.player.position=depot.exit_position()
	depot.process_wave(0.016)
	var boiler:Node=await wait_level(4)
	if not is_instance_valid(boiler):
		quit(1)
		return
	boiler.set_process(false)
	for i in range(4):
		await process_frame
	var before:Dictionary=get_meta("run_checkpoint",{}).duplicate()
	var boiler_ok:bool=boiler.money==46 and boiler.active_weapon_rarity()=="Rare" and boiler.chest!=null and before.district==4
	boiler.money=114
	boiler.restart_run()
	await process_frame
	await process_frame
	boiler=await wait_level(4)
	if not is_instance_valid(boiler):
		quit(1)
		return
	boiler.set_process(false)
	for i in range(4):
		await process_frame
	var reset:bool=boiler.money==46 and boiler.active_weapon_rarity()=="Rare" and boiler.chest.rarity==before.rarity
	exhaust(boiler)
	var finish:bool=boiler.wave_cleared and boiler.banner.text=="DISTRICT CLEARED" and boiler.gate_message.text.begins_with("FREIGHT YARD")
	print("DISTRICTS gate=",announced," snow=",depot_ok," boiler=",boiler_ok," restart=",reset," finish=",finish)
	quit(0 if announced and depot_ok and boiler_ok and reset and finish else 1)
