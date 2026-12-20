extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func touch(g:Node,i:int,p:Vector2,pressed:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=pressed
	g._input(e)
func drag(g:Node,i:int,p:Vector2,rel:Vector2) -> void:
	var e:=InputEventScreenDrag.new()
	e.index=i
	e.position=p
	e.relative=rel
	g._input(e)
func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_camera_mode(false)
	await process_frame
	var view:=root.get_visible_rect().size
	var left:=view*Vector2(0.34,0.54)
	var right:=view*Vector2(0.63,0.49)
	touch(g,12,left,true)
	touch(g,17,right,true)
	touch(g,18,left+Vector2(10,10),true)
	drag(g,12,left+Vector2(5,0),Vector2(5,0))
	var dead:bool=g.stick.length()==0.0
	drag(g,12,left+Vector2(44,-32),Vector2(39,-32))
	var analog:bool=g.stick.x>0.4 and g.stick.y< -0.3 and g.stick.length()<1.0
	g.set_look_sensitivity(2.0)
	drag(g,17,right+Vector2(60,0),Vector2(60,0))
	var concurrent:bool=is_equal_approx(g.yaw,-0.48) and g.touch_start==left and g.touch_id==12 and g.look_id==17
	touch(g,17,right,false)
	var independent:bool=g.touch_id==12 and g.look_id==-1 and g.stick.length()>0.4
	var previous:Vector3=g.player.position
	var expected:=Basis(Vector3.UP,g.yaw)*Vector3(g.stick.x,0,g.stick.y)
	g._process(1.0/60.0)
	var motion:Vector3=g.player.position-previous
	var relative:bool=motion.normalized().dot(expected.normalized())>0.99
	var ammo_initial:int=g.ammo
	touch(g,20,view-Vector2(122,126),true)
	var fire_and_move:bool=g.ammo==ammo_initial-1 and g.stick.length()>0.4
	touch(g,20,view-Vector2(122,126),false)
	touch(g,12,left,false)
	var released:bool=g.stick.length()==0.0 and g.touch_id==-1
	g.set_look_sensitivity(8.0)
	var clamped:bool=g.look_sensitivity==3.0
	g.refresh()
	var hud:bool=g.mobile_combat_hud.rounds==g.ammo and g.mobile_combat_hud.wave==g.wave and g.mobile_combat_hud.weapon=="PISTOL"
	var ok:bool=dead and analog and concurrent and independent and relative and fire_and_move and released and clamped and hud
	print("MOBILE ",[dead,analog,concurrent,independent,relative,fire_and_move,released,clamped,hud])
	quit(0 if ok else 1)
