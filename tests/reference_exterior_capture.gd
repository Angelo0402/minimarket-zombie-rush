extends SceneTree

var game:Node3D
var roof:=false
var market:=false

func _initialize()->void:
	call_deferred("capture")

func capture()->void:
	roof=OS.get_cmdline_user_args().has("--roof")
	market=OS.get_cmdline_user_args().has("--market")
	var path: String="res://levels/rooftop_relay.tscn" if roof else "res://main.tscn"
	game=load(path).instantiate()
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	game.set_camera_mode(false)
	game.pitch=0.040
	game.yaw=0.0
	game.player.position=Vector3(0.0,0.16,15.8) if roof else Vector3(-9.6,0.16,14.55)
	game.move_camera()
	if market:
		for occupant in game.wave_actors:
			occupant.queue_free()
		game.wave_actors.clear()
		var stack:RefCounted=game.minimarket_slice
		game.set_camera_mode(true)
		game.player.position=Vector3(stack.STACK_CENTER.x-0.43,0,stack.STACK_CENTER.z+1.35)
		game.equip(false)
		game.move_camera()
		for i in range(2):
			game.fire_cd=0.0
			game.fire()
			game.advance_shots(0.25)
		assert(stack.hp==0 and not game.map_boxes.has(stack.VOLUME))
		game.set_camera_mode(false)
		game.player.position=Vector3(-0.16,0.0,5.45)
		game.banner.hide()
		game.spawn_wave_actor("walker",Vector3(-0.10,0,0.05),4)
		game.spawn_wave_actor("runner",Vector3(1.70,0,1.10),5)
		game.spawn_wave_actor("walker",Vector3(0.68,0,2.76),6)
		var actor:Node3D=game.wave_actors.back()
		game.hit_wave_enemy(actor,actor.position+Vector3.UP,99)
		game.move_camera()
		await create_timer(0.75).timeout
		assert(game.drops.size()==1 and game.last_fallen==actor)
		if is_instance_valid(game.speed_pickup):
			game.speed_pickup.hide()
	elif not roof:
		for enemy in game.wave_actors:
			enemy.hide()
		var kiosk:Node=game.upgrade_kiosk
		assert(is_instance_valid(kiosk) and kiosk.nearby()==false)
		game.player.position=Vector3(-10.0,0.16,12.0)
		assert(kiosk.nearby())
		kiosk.open_shop()
		assert(kiosk.opened and kiosk.current_page=="upgrades")
		kiosk.show_page("arsenal")
		assert(kiosk.current_page=="arsenal")
		game.money=100
		kiosk.update_cards()
		kiosk.cards["smg"].pressed.emit()
		assert(game.money==70 and game.upgrades.has("smg") and game.special_ammo["smg"]>0)
		kiosk.show_page("upgrades")
		kiosk.update_cards()
		kiosk.cards["rapid"].pressed.emit()
		assert(game.money==45 and game.upgrades.has("rapid"))
		print("KIOSK_PURCHASES true: existing SMG and Rapid Fire real card signals debit 100 to 45")
		kiosk.close_shop()
		game.player.position=Vector3(-9.83,0.16,13.59)
		game.banner.hide()
		game.move_camera()
	else:
		# Retain real map and characters; the currently shipped wave is not the reference boss round.
		for i in range(game.wave_actors.size()):
			game.wave_actors[i].position=Vector3(-3.9+float(i)*6.8,0.16,7.3+float(i%2)*1.0)
		game.spawn_wave_actor("brute",Vector3(0.18,0.16,8.7),7)
		var brute:Node3D=game.wave_actors.back()
		assert(brute.get_node("CharacterSkeleton/Visual_Head").get_child_count()>=10)
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var prefix:=str(OS.get_environment("EXTERIOR_OUT"))
	var path_out:=prefix+("_rooftop.png" if roof else "_market.png" if market else "_kiosk.png")
	assert(image.save_png(path_out)==OK)
	print("EXTERIOR_CAPTURE ",path_out," ",image.get_size()," district=",game.district," blockers=",game.map_boxes.size())
	quit()
