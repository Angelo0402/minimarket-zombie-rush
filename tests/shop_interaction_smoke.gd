extends SceneTree
var g
var checks:Array[bool]=[]
func _initialize()->void:
	call_deferred("run")
func pose(p:Vector3,y:float)->void:
	g.player.position=p
	g.yaw=y
	g.move_camera()
	g.shop_interactions.update_prompt()
func key_y()->void:
	var e:=InputEventKey.new()
	e.keycode=KEY_Y
	e.physical_keycode=KEY_Y
	e.pressed=true
	root.push_input(e,true)
func touch(p:Vector2,down:bool,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.position=p
	e.index=5
	e.pressed=down
	if cancel: e.canceled=true
	root.push_input(e,true)
func state()->bool:
	return bool(g.player.get_meta("shop_reference_sunglasses",false))
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:
		await process_frame
	g.health=100
	var ammo:int=g.pistol_ammo
	var n:int=g.map_boxes.size()
	var h:int=hash(g.map_boxes)
	pose(Vector3(3.25,0,8.48),-0.18)
	var rack=g.shop_interactions
	print("ANCHOR ",rack.shown," Rect ",rack.hit_rect," camera ", g.camera.position, " anchor projected ",g.camera.unproject_position(rack.ANCHOR))
	checks.append(rack.shown)
	key_y()
	await process_frame
	checks.append(state() and is_equal_approx(rack.carousel.rotation.y,PI/2))
	var at:Vector2=rack.hit_rect.get_center()
	touch(at,true)
	print("DOWN ",rack.finger," ",rack.shown," rect ",rack.hit_rect," pos ",g.player.position)
	touch(at,false)
	await process_frame
	print("UP ",rack.finger," ",rack.shown, " state ",state()," pos ",g.player.position," aim ",g.yaw," roles ",g.look_id," ",g.shoot_touch) 
	checks.append(not state() and g.pistol_ammo==ammo and g.look_id==-1 and g.shoot_touch==-1)
	touch(at,true)
	touch(at,false,true)
	await process_frame
	checks.append(not state())
	var y:=InputEventJoypadButton.new()
	y.button_index=JOY_BUTTON_Y
	y.pressed=true
	root.push_input(y,true)
	await process_frame
	checks.append(state())
	pose(Vector3(2.65,0,7.26),2.02)
	key_y()
	await process_frame
	checks.append(not rack.shown and state())
	pose(Vector3(2.65,0,10.5),-1.13)
	key_y()
	await process_frame
	checks.append(not rack.shown and state())
	pose(Vector3(3.25,0,8.48),-0.18)
	g.map_boxes.append(AABB(Vector3(3.71,.2,6.45),Vector3(.22,2.2,1.1)))
	rack.update_prompt()
	key_y()
	await process_frame
	checks.append(not rack.shown and state())
	g.map_boxes.pop_back()
	paused=true
	rack.update_prompt()
	key_y()
	checks.append(not rack.shown and state())
	paused=false
	checks.append(g.map_boxes.size()==n and hash(g.map_boxes)==h)
	print("SHOP_INTERACTION ",checks," collision ",n,"/",h)
	quit(0 if not checks.has(false) else 1)
