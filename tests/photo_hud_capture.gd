extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	game.set_camera_mode(false)
	game.player.position=Vector3(0,0,5.85)
	game.yaw=0.0
	game.pitch=-0.02
	game.health=81
	game.money=8
	game.wave=3
	game.banner.hide()
	game.move_camera()
	game.refresh()
	await process_frame
	await process_frame
	var view:=root.get_visible_rect()
	var hud:Control=game.mobile_combat_hud
	var regions:Array=hud.regions()
	var start:Rect2=game.pause_panel.start_button.get_global_rect()
	var fire:Vector2=game.fire_button_center()
	var stick:=Vector2(122,view.size.y-126)
	var touch_regions:=[Rect2(stick-Vector2(77,77),Vector2(154,154)),Rect2(fire-Vector2(90,90),Vector2(180,180))]
	var ok:=view.size.aspect()>1.65 and view.encloses(start)
	for r:Rect2 in regions:
		ok=ok and view.encloses(r.grow(8)) and not r.intersects(start)
	for r:Rect2 in touch_regions:
		ok=ok and view.encloses(r) and not r.intersects(start)
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()==1:
		await RenderingServer.frame_post_draw
		var failure:=root.get_texture().get_image().save_png(args[0])
		ok=ok and failure==OK
	print("PHOTO HUD actual viewport=",view.size," physical_window=",DisplayServer.window_get_size()," safe_layout=",ok)
	quit(0 if ok else 1)
