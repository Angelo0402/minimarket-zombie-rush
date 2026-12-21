extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	var hud=g.night_hud
	if not is_instance_valid(hud):
		print("FAIL missing Night District HUD on default Play")
		quit(1)
		return
	g.set_process(false)
	var unique:bool=g.ui.find_children("NightDistrictHUD","Control",true,false).size()==1 and not g.mobile_combat_hud.is_visible_in_tree()
	var reticle_kept:bool=g.reticle.is_visible_in_tree() and hud.mouse_filter==Control.MOUSE_FILTER_IGNORE
	var no_arc:bool=not is_instance_valid(g.night_combat) and not is_instance_valid(hud.get_node_or_null("ArcDischarge"))
	g.money=87
	g.health=71
	g.wave=4
	g.pistol_ammo=9
	g.grenades=2
	g.equip(false)
	g.fire_cd=0
	g.fire()
	g.throw_button.pressed.emit()
	g.refresh()
	hud._process(0.016)
	var live:bool=hud.cash==87 and hud.hp==71 and hud.wave_number==4 and hud.ammo_count==8 and hud.grenade_count==1 and hud.weapon=="pistol"
	g.player.position=Vector3(0,0,61.5)
	for j in 70:
		g.player.position=g.constrain_move(g.player.position,g.player.position+Vector3(0,0,.1))
	var same:bool=g.player.position.z>66 and hud==g.night_hud and hud.is_visible_in_tree() and not g.mobile_combat_hud.is_visible_in_tree()
	g.pistol_ammo=2
	g.equip(false)
	g.rifle_pickup_notice_until=g.tick+1.0
	g.refresh()
	hud._process(0.016)
	var notices:bool=hud.open_ammo_warning=="LOW AMMO" and hud.open_pickup_notice
	print("WORLD NIGHT HUD unique=",unique," no_arc=",no_arc," live=",live," north=",same," reticle=",reticle_kept," notices=",notices)
	quit(0 if unique and no_arc and live and same and reticle_kept and notices else 1)
