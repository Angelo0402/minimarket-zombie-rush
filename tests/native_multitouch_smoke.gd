extends SceneTree
func _initialize()->void:
	call_deferred("run")
func tap(i:int,p:Vector2,pressed:bool,canceled:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=pressed
	e.canceled=canceled
	root.push_input(e,true)
func drag(i:int,p:Vector2,rel:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=i
	e.position=p
	e.relative=rel
	root.push_input(e,true)
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 900:
		if not g.intro_playing:break
		await process_frame
	if g.intro_playing or not g.is_open_world_run() or not is_instance_valid(g.night_hud):
		print("FAIL real shoulder gameplay / HUD not ready");quit(1);return
	# Control only time progression; events still dispatch through the root viewport.
	g.set_process(false)
	g.reset_controls()
	g.fire_cd=0.
	g.equip(false)
	var v:=root.get_visible_rect().size
	var left:=v*Vector2(.30,.48)
	var right:=v*Vector2(.68,.48)
	var gun:Vector2=g.fire_button_center()
	tap(8,left,true)
	drag(8,left+Vector2(0,-75),Vector2(0,-75))
	tap(2,right,true)
	var yaw0:float=g.yaw
	drag(2,right+Vector2(35,0),Vector2(35,0))
	var old:Vector3=g.player.position
	var ammo:int=g.ammo
	tap(13,gun,true)
	g._process(.016)
	var phase1:bool=g.touch_id==8 and g.look_id==2 and g.shoot_touch==13 and g.ammo==ammo-1 and g.yaw!=yaw0 and old.distance_to(g.player.position)>.02
	tap(13,left,false,true)
	tap(14,gun,true)
	var before_cancel:bool=g.pending_touch_shot
	tap(14,gun,false,true)
	var cancel:bool=before_cancel and not g.pending_touch_shot and g.touch_id==8
	tap(15,gun,true)
	tap(15,right,false)
	var queued:bool=g.pending_touch_shot and g.shoot_touch<0 and g.touch_id==8
	g._process(.35)
	var phase2:bool=g.ammo==ammo-2 and not g.pending_touch_shot and g.touch_id==8 and g.look_id==2
	tap(8,gun,false)
	var phase3:bool=g.touch_id<0 and g.look_id==2 and g.stick==Vector2.ZERO
	g.reset_controls()
	var ok:bool=phase1 and cancel and queued and phase2 and phase3 and g.look_id<0 and g.shoot_touch<0
	print("NATIVE MULTITOUCH ", [phase1,cancel,queued,phase2,phase3,ok])
	quit(0 if ok else 1)
