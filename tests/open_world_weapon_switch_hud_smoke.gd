extends SceneTree
func _initialize():run.call_deferred()
func tap(p:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=p
	e.pressed=down
	root.push_input(e,true)
func run():
	change_scene_to_file("res://menu/title.tscn");await scene_changed
	current_scene.play.pressed.emit();await scene_changed
	var g=current_scene
	for i in 900:
		if not g.intro_playing:break
		await process_frame
	g.weapon_collected=true
	g.rifle_ammo=g.rifle_capacity()
	g.equip(false)
	g.refresh()
	await process_frame
	var b:Button=g.switch_button
	var r:Rect2=b.get_global_rect()
	var fire:Vector2=g.fire_button_center()
	var near:=fire.clamp(r.position,r.end)
	var hp:int=g.pistol_ammo
	var rifle:int=g.rifle_ammo
	var ok:bool=b.is_visible_in_tree() and r.size.x>=150 and r.size.y>=68 and not r.intersects(g.throw_button.get_global_rect()) and not r.intersects(g.player_dash.button.get_global_rect()) and near.distance_to(fire)>=90
	var taps:=0
	var emitted:=[0]
	b.pressed.connect(func():emitted[0]+=1)
	for p:Vector2 in [r.position+Vector2(3,3),r.end-Vector2(3,3),r.get_center()]:
		tap(p,true)
		await process_frame
		tap(p,false)
		await process_frame
		taps+=1
		ok=ok and emitted[0]==taps and g.using_rifle==(taps%2==1) and g.shoot_touch<0 and not g.shoot_mouse and not g.pending_touch_shot and g.player_dash.active_left==0 and g.player_dash.cooldown_left==0 and g.pistol_ammo==hp and g.rifle_ammo==rifle
	print("SWITCH HUD ",ok," area=",r," fire clearance=",near.distance_to(fire)," native presses=",emitted[0]," equips=",taps)
	quit(0 if ok else 1)
