extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var scene:PackedScene=load("res://main.tscn")
	var g=scene.instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	await process_frame
	g.pistol_ammo=0
	var old_interval:float=g.trigger_interval()
	g.fire()
	var base:bool=g.pistol_ammo==g.PISTOL_CAPACITY and g.shots_in_flight.is_empty()
	var k:CanvasLayer=g.upgrade_kiosk
	g.player.position=Vector3(-10,0,11.8)
	await process_frame
	k.action.pressed.emit()
	var reject:bool=k.opened and not k.choose("extended_mag") and g.rifle_ammo==0
	g.money=40
	g.weapon_collected=true
	g.rifle_ammo=4
	k.update_cards()
	k.cards["extended_mag"].pressed.emit()
	var ext:bool=g.money==22 and g.upgrades.has("extended_mag") and g.rifle_capacity()==12 and g.rifle_ammo==4 and not k.choose("extended_mag")
	k.cards["quick_reload"].pressed.emit()
	var quick:bool=g.money==0 and g.upgrades.has("quick_reload") and not k.choose("quick_reload")
	k.close_shop()
	g.fire_cd=0.0
	g.pistol_ammo=0
	g.fire()
	var shot:bool=g.pistol_ammo==11 and g.shots_in_flight.size()==1 and is_equal_approx(g.fire_cd,old_interval)
	g.spawn_ammo_drop(g.player.position)
	g.update_ammo_drops(0.016)
	var refill:bool=g.rifle_ammo==12
	g.load_next_district()
	var next:Node=await g.stage_loader.finished
	var carried:bool=next.district==2 and next.upgrades.has("extended_mag") and next.upgrades.has("quick_reload") and next.rifle_capacity()==12 and next.rifle_ammo==12
	next.save_checkpoint(false)
	next.upgrades.clear()
	next.rifle_ammo=0
	next.restore_run_checkpoint()
	var checkpoint:bool=next.upgrades.has("extended_mag") and next.upgrades.has("quick_reload") and next.rifle_ammo==12
	var ok:=base and reject and ext and quick and shot and refill and carried and checkpoint
	print("ARMORY ", [base,reject,ext,quick,shot,refill,carried,checkpoint])
	quit(0 if ok else 1)
