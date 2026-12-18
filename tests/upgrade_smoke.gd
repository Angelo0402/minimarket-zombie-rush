extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	await process_frame
	var kiosk:CanvasLayer=g.upgrade_kiosk
	kiosk.open_shop()
	var ok:bool=not paused and not kiosk.opened
	g.player.position=Vector3(-10,0,11.8)
	await process_frame
	ok=ok and kiosk.action.visible
	kiosk.action.pressed.emit()
	ok=ok and paused and kiosk.opened and not kiosk.choose("minigun") and g.money==0
	g.money=95
	kiosk.update_cards()
	kiosk.cards["minigun"].pressed.emit()
	ok=ok and g.money==65 and g.special_weapon=="minigun" and g.special_ammo.minigun==24
	kiosk.cards["minigun"].pressed.emit()
	ok=ok and g.money==65
	kiosk.cards["flame"].pressed.emit()
	ok=ok and g.money==25 and g.special_weapon=="flame" and g.special_ammo.flame==14
	kiosk.cards["rapid"].pressed.emit()
	ok=ok and g.money==0 and g.upgrades.has("rapid")
	kiosk.close_shop()
	ok=ok and not paused and not kiosk.menu.visible
	g.player.position=Vector3(0,0,16.5)
	g.move_camera()
	g.stream_flamethrower(0.016)
	ok=ok and g.special_ammo.flame==13 and g.fx.active and g.shots_in_flight.is_empty()
	g.fx.end_flame()
	g.equip_special("minigun")
	g.fire_cd=0.0
	g.fire()
	ok=ok and g.special_ammo.minigun==23 and g.shots_in_flight.back().mode=="minigun" and g.fire_cd<0.10
	g.equip(false)
	ok=ok and g.hold_fire_allowed() and g.trigger_interval()<0.22
	g.fire_cd=0.0
	g.fire()
	ok=ok and g.pistol_ammo==11
	g.spawn_ammo_drop(g.player.position)
	g.update_ammo_drops(0.016)
	ok=ok and g.pistol_ammo==12 and g.special_ammo.minigun==24 and g.special_ammo.flame==14 and g.rifle_ammo==0 and g.ammo_drops.is_empty()
	# World loot is deterministic, not a purchase. The third kill must emit a crate.
	g.enemies_downed=2
	g.hit_wave_enemy(g.wave_actors[0],g.wave_actors[0].position+Vector3.UP,99)
	await create_timer(0.52).timeout
	ok=ok and g.ammo_drops.size()==1
	g.equip_special("minigun")
	g.load_next_district()
	var next:Node=await g.stage_loader.finished
	ok=ok and next.upgrades.size()==3 and next.special_weapon=="minigun" and next.special_ammo.minigun==24 and next.special_ammo.flame==14
	print("PASS kiosk, coin guard, both special weapons, rapid hold, Max Ammo pickup/drop and persistence" if ok else "FAIL market integration")
	quit(0 if ok else 1)
