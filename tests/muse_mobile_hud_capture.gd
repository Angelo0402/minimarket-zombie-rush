extends SceneTree
## PRUEBA capture: Title->Play, Figma-inspired original mobile HUD, clean HUD fire+reload/jump/crouch, essentials only.
var dir:="/tmp"; var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/hud_%02d.png"%[dir,frame_no]); frame_no+=1
func _initialize()->void:
	root.size=Vector2i(1280,720)
	var out:=OS.get_cmdline_user_args()
	if out.size()>0: dir=out[0]
	call_deferred("run")
func run()->void:
	var title:Node=(load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title); current_scene=title
	await process_frame
	title.play.pressed.emit()
	var g:Node=null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g): print("HUD CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health=100; g.money=120; g.equip(false); g.pistol_ammo=g.PISTOL_CAPACITY
	g.player.position=Vector3(0,0,5.85); g.yaw=0.0; g.pitch=-0.10; g.move_camera(); g.refresh()
	var hud:Control=g.night_hud
	var ok:bool=is_instance_valid(hud) and hud.action_buttons.size()==4 and not g.throw_button.visible and not g.switch_button.visible
	for i in 6: await process_frame; shot()
	g.equip(false); g.pistol_ammo=g.PISTOL_CAPACITY; g.refresh()
	var ammo0:int=g.pistol_ammo
	g.fire_cd=0.0; g.fire()
	for i in 6: await process_frame; shot()
	var fired:bool=g.pistol_ammo==ammo0-1
	hud._action_press("reload")
	for i in 6: await process_frame; shot()
	var reloaded:bool=g.pistol_ammo==g.PISTOL_CAPACITY
	hud._action_press("jump")
	for i in 8: await process_frame; shot()
	hud._action_press("crouch")
	for i in 6: await process_frame; shot()
	var crouched:bool=hud.crouched and g.player.scale.y<0.9
	hud._action_press("crouch")
	for i in 6: await process_frame; shot()
	print("HUD CAPTURE fired=",fired," reloaded=",reloaded," crouched=",crouched," buttons=",hud.action_buttons.size()," frames=",frame_no," ","PASS" if ok and fired and reloaded and crouched else "FAIL")
	quit(0 if ok and fired and reloaded and crouched else 1)
