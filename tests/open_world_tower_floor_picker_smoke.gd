extends SceneTree
## Live scene, lift tweens, and physical input events on the active viewport.
var errors:Array[String]=[]
var g
func _initialize()->void: call_deferred("run")
func ck(v:bool,label:String)->void:
	if not v: errors.append(label)
func key(k:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=down
	root.push_input(e,true)
func touch(pos:Vector2,idx:int,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=idx
	e.position=pos
	e.pressed=down
	root.push_input(e,true)
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1200:
		if not g.intro_playing:break
		await process_frame
	var l=g.tower_lift
	g.player.position=Vector3(14.5,0,84)
	await process_frame
	var before:Vector3=g.player.position
	var ammo:int=g.pistol_ammo
	key(KEY_E,true)
	key(KEY_E,false)
	ck(l.selecting and l.selector.visible and l.choices.size()==5,"E opens five destinations")
	if not l.selecting:
		print("FAIL ",errors)
		quit(1)
		return
	var current_disabled:=0
	for b in l.choices:
		if b.disabled: current_disabled+=1
	ck(current_disabled==1 and l.choices[0].disabled,"only current floor disabled")
	var size:Vector2=root.get_visible_rect().size
	touch(size*Vector2(.06,.83),1,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=1
	drag.position=size*Vector2(.06,.60)
	drag.relative=Vector2(0,-100)
	root.push_input(drag,true)
	touch(size*Vector2(.93,.8),3,true)
	key(KEY_SHIFT,true)
	var dash:=InputEventJoypadButton.new()
	dash.button_index=JOY_BUTTON_A
	dash.pressed=true
	root.push_input(dash,true)
	for i in 10:await process_frame
	ck(g.player.position.distance_to(before)<.002 and g.pistol_ammo==ammo and g.player_dash.active_left==0 and g.stick==Vector2.ZERO and g.shoot_touch<0,"input leaks while choosing")
	touch(size*Vector2(.93,.8),3,false)
	touch(size*Vector2(.06,.6),1,false)
	dash.pressed=false
	root.push_input(dash,true)
	key(KEY_SHIFT,false)
	var cancel:Button=l.selector.find_child("Cancel",true,false)
	ck(is_instance_valid(cancel),"visible cancel button")
	if is_instance_valid(cancel):cancel.pressed.emit()
	ck(not l.selecting and not paused,"cancel button closes modal without pausing")
	l.action.pressed.emit()
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	ck(not paused,"Escape erroneously pauses game instead of closing the selector")
	if paused:
		g.pause_panel.toggle_pause()
	if l.selecting:l.cancel_selector()
	ck(not l.selecting and not l.riding and l.floor==1 and g.touch_id<0 and g.look_id<0 and not g.shoot_mouse and not g.pending_touch_shot and g.stick==Vector2.ZERO,"cancel preserves street and clears sticky gestures")
	l.action.pressed.emit()
	ck(l.selecting,"action reopens")
	await process_frame
	var roof_pos:Vector2=l.choices[4].get_global_rect().get_center()
	touch(roof_pos,7,true)
	await process_frame
	touch(roof_pos,7,false)
	await process_frame
	ck(l.riding and not l.selecting,"roof button accepts physical screen touch")
	if not l.riding:
		print("FAIL native touch ",errors," pos=",roof_pos)
		quit(1)
		return
	var token:int=l.trip
	l._arrive(1,3,token-1)
	l._finish(token-1)
	ck(l.floor==1 and l.riding,"stale arrival/finish ignored")
	for i in 180:
		if not l.riding:break
		await process_frame
	ck(g.tower_floor_id()==5 and l.floor==5 and not l.riding,"arrived roof")
	l.action.pressed.emit()
	l.choices[0].pressed.emit()
	for i in 180:
		if not l.riding:break
		await process_frame
	ck(l.floor==1 and g.tower_floor_id()==1 and g.player.position.distance_to(before)<.3 and not l.selecting and not l.riding,"direct return street")
	print("PICKER ", "PASS" if errors.is_empty() else str(errors))
	quit(0 if errors.is_empty() else 1)
