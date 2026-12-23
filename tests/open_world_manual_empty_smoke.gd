extends SceneTree

var failures:Array[String]=[]
var g
func _initialize()->void:
	call_deferred("run")
func check(ok:bool, label:String)->void:
	if not ok:
		failures.append(label)
		push_error(label)
func frames(n:int)->void:
	for _i in n: await process_frame
func touch(down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=3
	e.position=g.fire_button_center()
	e.pressed=down
	root.push_input(e,true)
func key_q()->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=KEY_Q
		e.pressed=down
		root.push_input(e,true)
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for _i in 1000:
		if not g.intro_playing: break
		await process_frame
	check(not g.intro_playing and g.is_open_world_run(),"real open-world Play")
	var hud=g.mobile_combat_hud
	var pickup=g.rifle_drop
	if not is_instance_valid(pickup):
		check(false,"missing ordinary pickup")
		quit(1)
		return
	g.player.position=pickup.position
	await frames(3)
	check(g.weapon_collected and g.using_rifle and not is_instance_valid(pickup),"proximity pickup")
	var rifle=g.rifle_mesh
	var pistol:int=g.pistol_ammo
	g.rifle_ammo=2
	g.sync_weapon()
	touch(true)
	check(g.shoot_touch==3,"FIRE finger captured")
	await frames(60)
	touch(false)
	check(g.using_rifle and g.rifle_ammo==0 and g.ammo==0 and g.rifle_mesh==rifle and rifle.visible and not g.pistol_mesh.visible,"held rifle retains visible empty model")
	check(g.pistol_ammo==pistol,"no pistol fire after depletion")
	await frames(45)
	var before:int=g.dry_click_count
	var shots:int=g.shots_in_flight.size()
	touch(true)
	check(g.shots_in_flight.size()==shots and not g.muzzle_sprite.visible and g.light_flash.light_energy==0.0,"dry press has no projectile/flash")
	touch(false)
	var after:int=g.dry_click_count
	check(after==before+1 and is_instance_valid(g.dry_click),"one new click on fresh press")
	check(g.fire_focus_left<=0 and g.rifle_ammo==0 and g.shoot_touch==-1,"no focus/input/ammo leak")
	g.pause_panel.start_button.pressed.emit()
	touch(true)
	touch(false)
	await frames(3)
	check(paused and g.dry_click_count==after and g.rifle_ammo==0 and g.shoot_touch==-1 and g.player_dash.active_left==0.0,"dry input while paused has no effect")
	g.pause_panel.resume_button.pressed.emit()
	key_q()
	check(not g.using_rifle and g.special_weapon=="" and g.pistol_mesh.visible,"manual Q selects pistol")
	for mode in ["smg","burst_rifle","flame"]:
		if mode=="flame":
			g.money+=100
			check(g.buy_upgrade(mode),"purchase flame")
		else:
			check(g.claim_mystery_weapon(mode,"Common"),"claim "+mode)
		g.special_ammo[mode]=2 if mode=="burst_rifle" else 1
		g.sync_weapon()
		var model=g.special_meshes[mode]
		await frames(45)
		touch(true)
		await frames(65)
		touch(false)
		check(g.special_weapon==mode and g.ammo==0 and g.special_ammo[mode]==0 and model.visible and not g.pistol_mesh.visible,"empty selection "+mode)
		check(g.burst_left==0 and not g.flame_sound.playing,"no pending burst/flame "+mode)
		check(g.refill_owned_ammo() and g.special_weapon==mode and g.ammo==g.special_capacity(mode),"refill selected "+mode)
	check(g.mobile_combat_hud==hud and g.shoot_touch==-1 and not paused,"same HUD and no stale input")
	print("MANUAL EMPTY TITLE/PLAY failures=",failures)
	quit(0 if failures.is_empty() else 1)
