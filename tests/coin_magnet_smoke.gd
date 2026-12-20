extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_camera_mode(false)
	await process_frame
	g.player.position=Vector3(0,0,24)
	g.spawn_wave_coin(Vector3(1.55,0,24),7)
	g.process_wave(0.016)
	var base:bool=g.money==0 and g.drops.size()==1
	var k:CanvasLayer=g.upgrade_kiosk
	g.player.position=Vector3(-10,0,11.8)
	await process_frame
	k.action.pressed.emit()
	var reject:bool=k.opened and not k.choose("coin_magnet") and g.money==0
	var rows:bool=k.cards.size()==6 and k.cards["coin_magnet"].get_parent().get_child_count()==3 and k.cards["rapid"].get_parent().get_child_count()==3
	g.money=16
	k.update_cards()
	k.cards["coin_magnet"].pressed.emit()
	var buy:bool=g.money==0 and g.upgrades.has("coin_magnet") and not k.choose("coin_magnet")
	k.close_shop()
	g.player.position=Vector3(0,0,24)
	g.process_wave(0.016)
	var pull:bool=g.money==7 and g.drops.is_empty()
	g.set_camera_mode(true)
	g.spawn_wave_coin(Vector3(-1.55,0,24),9)
	g.process_wave(0.016)
	var above:bool=g.money==16 and g.drops.is_empty()
	g.player.position=Vector3(-14.45,0,21)
	g.spawn_wave_coin(Vector3(-15.80,0,21),11)
	g.process_wave(0.016)
	var blocked:bool=g.money==16 and g.drops.size()==1
	g.player.position=Vector3(-14.45,0,14.7)
	g.spawn_wave_coin(Vector3(-15.8,0,14.7),5)
	g.process_wave(0.016)
	var open_gate:bool=g.money==21 and g.drops.size()==1
	g.load_next_district()
	var next:Node=await g.stage_loader.finished
	var transfer:bool=next.district==2 and next.upgrades.has("coin_magnet") and next.money==21
	next.save_checkpoint(false)
	next.upgrades.clear()
	next.restore_run_checkpoint()
	var restore:bool=next.upgrades.has("coin_magnet")
	var ok:=base and reject and rows and buy and pull and above and blocked and open_gate and transfer and restore
	print("COIN MAGNET ",[base,reject,rows,buy,pull,above,blocked,open_gate,transfer,restore])
	quit(0 if ok else 1)
