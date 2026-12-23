extends SceneTree
var flags:Dictionary={}
func _initialize()->void: call_deferred("run")

func touch(id:int,point:Vector2,down:bool,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=point
	e.pressed=down
	e.canceled=cancel
	root.push_input(e,true)

func drag(id:int,start:Vector2,d:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=start+d
	e.relative=d
	root.push_input(e,true)


# Exercise the real open-world route with native viewport touch events.
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	var left:=root.get_visible_rect().size*Vector2(.23,.61)
	var fire:Vector2=g.fire_button_center()
	var pause_point:Vector2=g.pause_panel.start_button.get_global_rect().get_center()
	var ammo:int=g.ammo
	var pos:Vector3=g.player.position
	var camera_switch:=false
	for b in g.find_children("*","BaseButton",true,false):
		if b is Button and (b.text.strip_edges().to_upper()=="CAMERA" or b.name.to_lower()=="camerabutton"):
			camera_switch=true
	flags["shoulder_only"]=not camera_switch and not g.has_method("set_camera_mode")
	touch(3,left,true)
	drag(3,left,Vector2(12,-50))
	touch(5,fire,true)
	await frames(35)
	flags["held"]=g.touch_id==3 and g.shoot_touch==5 and g.ammo<ammo and pos.distance_to(g.player.position)>.01
	touch(7,pause_point,true)
	touch(7,pause_point,false)
	flags["pause_clears_both"]=paused and g.touch_id<0 and g.shoot_touch<0 and not g.pending_touch_shot and g.stick==Vector2.ZERO
	pos=g.player.position
	ammo=g.ammo
	g.pause_panel.resume_button.pressed.emit()
	drag(3,left,Vector2(12,-40))
	drag(5,fire,Vector2(-22,-16))
	await frames(35)
	flags["no_ghost_drag"]=not paused and g.touch_id<0 and g.shoot_touch<0 and g.ammo==ammo and pos.distance_to(g.player.position)<.001
	touch(3,left,false)
	touch(5,fire,false)
	await frames(35)
	flags["no_ghost_release"]=g.ammo==ammo and pos.distance_to(g.player.position)<.001 and not g.pending_touch_shot
	touch(3,left,true)
	drag(3,left,Vector2(5,55))
	touch(5,fire,true)
	await frames(25)
	flags["reacquired"]=g.touch_id==3 and g.shoot_touch==5 and g.ammo<ammo and pos.distance_to(g.player.position)>.01
	touch(3,left,false)
	touch(5,fire,false)
	flags["released"]=g.touch_id<0 and g.shoot_touch<0
	print("SHOULDER MULTITOUCH PAUSE ",flags)
	quit(1 if flags.values().has(false) else 0)

func frames(count:int)->void:
	for i in range(count):
		await process_frame
