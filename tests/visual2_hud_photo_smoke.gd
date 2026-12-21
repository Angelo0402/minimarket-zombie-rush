extends SceneTree
## Visual2 HUD photo layout: real night scene, real state, no fake values.
func _initialize()->void:
	call_deferred("run")

func run()->void:
	root.size=Vector2i(1560,720)
	var g:Node=load("res://levels/night_district.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	for i in 30:
		await process_frame
	g.intro_playing=false
	g.health=73
	g.money=40
	g.wave=2
	g.grenades=2
	g.pistol_ammo=4
	g.sync_weapon()
	g.refresh()
	g.player.position=Vector3(0.6,0,13.8)
	g.yaw=0.05
	g.pitch=-0.08
	g.move_camera()
	for i in 20:
		await process_frame
	var hud:Control=g.night_hud
	var view:=root.get_visible_rect()
	var checks:={}
	checks["hud_values_real"]=hud.hp==73 and hud.cash==40 and hud.wave_number==2 and hud.ammo_count==4 and hud.grenade_count==2 and hud.weapon=="pistol"
	checks["reticle_label_hidden"]=not g.reticle.visible
	var grenade_c:Vector2=g.throw_button.get_global_rect().get_center()
	var reload_c:Vector2=hud.reload_button.get_global_rect().get_center()
	var dash_c:Vector2=g.player_dash.button.get_global_rect().get_center()
	var fire_c:Vector2=g.fire_button_center()
	checks["cluster_photo_order"]=grenade_c.y<reload_c.y and reload_c.y<dash_c.y and fire_c.x>dash_c.x and absf(reload_c.x-dash_c.x)<2.0
	checks["cluster_in_view"]=view.encloses(g.throw_button.get_global_rect()) and view.encloses(hud.reload_button.get_global_rect()) and view.encloses(g.player_dash.button.get_global_rect())
	checks["ammo_pill_top_right"]=g.switch_button.get_global_rect().position.y<80.0 and g.switch_button.get_global_rect().end.x>view.size.x-40.0
	checks["pointer_blocks_reload"]=hud.pointer_blocks(reload_c)
	# Reload is real: tops pistol magazine, ammo syncs, then disables.
	hud._reload_press()
	checks["reload_real"]=g.pistol_ammo==g.PISTOL_CAPACITY and g.ammo==g.PISTOL_CAPACITY
	for i in 5:
		await process_frame
	checks["reload_disabled_full"]=hud.reload_button.disabled
	# Back to photo state for capture (real values set on the game).
	g.pistol_ammo=4
	g.sync_weapon()
	g.refresh()
	for i in 10:
		await process_frame
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()==1:
		await RenderingServer.frame_post_draw
		checks["capture_saved"]=root.get_texture().get_image().save_png(args[0])==OK
	print("VISUAL2_HUD ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
