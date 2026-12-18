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


# Two fresh stock D9 starts; the only inputs are viewport touch events.
func run()->void:
	for mode:bool in [false,true]:
		await trial(mode)
	quit(1 if flags.size()!=10 or flags.values().has(false) else 0)

func trial(mode:bool)->void:
	var g:Node=load("res://levels/night_district.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await process_frame
	g.set_camera_mode(mode)
	var left:=root.get_visible_rect().size*Vector2(.23,.61)
	var btn:Vector2=g.pause_panel.camera_button.get_global_rect().get_center()
	var fire:Vector2=g.fire_button_center()
	var tag:=str(mode)
	touch(3,left,true)
	drag(3,left,Vector2(12,-50))
	var ammo:int=g.ammo
	touch(5,fire,true)
	var pos:Vector3=g.player.position
	await frames(35)
	print("initial touch ",g.touch_id," ammo ",ammo," -> ",g.ammo," moved ",pos.distance_to(g.player.position)," stick ",g.stick)
	flags[tag+"held"]=g.touch_id==3 and g.shoot_touch==5 and g.ammo<ammo and pos.distance_to(g.player.position)>.01
	touch(7,btn,true)
	touch(7,btn,false)
	pos=g.player.position
	ammo=g.ammo
	drag(3,left,Vector2(12,-40))
	drag(5,fire,Vector2(-22,-16))
	await frames(35)
	flags[tag+"still_held_no_motion"]=g.touch_id<0 and pos.distance_to(g.player.position)<.001
	flags[tag+"still_held_no_shot"]=g.shoot_touch<0 and not g.pending_touch_shot and g.ammo==ammo
	await snap(tag+"_held")
	touch(5,fire,false)
	touch(3,left,false)
	await frames(35)
	flags[tag+"released"]=g.top_down!=mode and pos.distance_to(g.player.position)<.001 and g.ammo==ammo and g.shoot_touch<0 and g.touch_id<0 and not g.pending_touch_shot
	touch(3,left,true)
	drag(3,left,Vector2(5,55))
	touch(5,g.fire_button_center(),true)
	await frames(25)
	flags[tag+"reacquired"]=g.ammo<ammo and pos.distance_to(g.player.position)>.01
	touch(3,left,false)
	touch(5,g.fire_button_center(),false)
	print("mode=",mode," results=",flags)
	g.queue_free()
	await process_frame

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func snap(tag:String)->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(tag+".png"))
