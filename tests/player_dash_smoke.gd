extends SceneTree

func _initialize()->void:
	call_deferred("run")

func tap(i:int,p:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=pressed
	root.push_input(e,true)

func drag(i:int,p:Vector2,relative:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=i
	e.position=p
	e.relative=relative
	root.push_input(e,true)

func key(physical:Key,pressed:bool,echo:=false)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=physical
	e.keycode=physical
	e.pressed=pressed
	e.echo=echo
	root.push_input(e,true)

func ready_again(g:Node3D)->void:
	g.reset_controls()
	g.player_dash.step(g,1.4)
	g.fire_cd=0.0

func actual_multitouch(g:Node3D,use_top:bool)->bool:
	ready_again(g)
	g.set_camera_mode(use_top)
	g.player.position=Vector3(0,0,25.5)
	# In shoulder mode the stick is transformed by yaw, unlike overhead.
	g.yaw=0.0 if use_top else PI*0.5
	g.move_camera()
	var dash_at:Vector2=g.player_dash.button.get_global_rect().get_center()
	var left:=root.get_visible_rect().size*Vector2(0.27,0.5)
	var right:=root.get_visible_rect().size*Vector2(0.68,0.45)
	tap(8,left,true)
	drag(8,left+Vector2(0,-85),Vector2(0,-85))
	tap(9,right,true)
	var weapon:Vector2=g.fire_button_center()
	var ammo:int=g.ammo
	tap(11,weapon,true)
	if use_top:
		drag(9,right+Vector2(72,0),Vector2(72,0))
	var old:Vector3=g.player.position
	tap(12,dash_at,true)
	g._process(0.18)
	var moved:Vector3=g.player.position-old
	var v:Vector3=Vector3(0,0,-1) if use_top else Vector3(-1,0,0)
	var controls:bool=g.touch_id==8 and g.look_id==9 and g.shoot_touch==11
	var burst:bool=moved.dot(v)>2.0 and absf(moved.length()-2.16)<0.02
	var fired:bool=g.ammo==ammo-1
	var current:float=g.player_dash.cooldown_left
	tap(12,dash_at,false)
	tap(12,dash_at,true)
	var cooling:bool=g.player_dash.active_left==0.0 and g.player_dash.cooldown_left==current and g.player_dash.button.disabled and g.player_dash.gauge.value<1.0
	tap(12,dash_at,false)
	tap(11,weapon,false)
	tap(9,right,false)
	tap(8,left,false)
	g.player_dash.step(g,1.5)
	return controls and burst and fired and cooling and not g.player_dash.button.disabled and g.player_dash.gauge.value==1.0

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	for enemy in g.wave_actors:
		enemy.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	var dash_rect:Rect2=g.player_dash.button.get_global_rect()
	var fire_at:Vector2=g.fire_button_center()
	var separate:bool=not dash_rect.intersects(g.switch_button.get_global_rect()) and not dash_rect.intersects(g.throw_button.get_global_rect()) and fire_at.distance_to(fire_at.clamp(dash_rect.position,dash_rect.end))>90.0
	var shoulder:=actual_multitouch(g,false)
	var overhead:=actual_multitouch(g,true)
	ready_again(g)
	g.set_camera_mode(false)
	g.player.position=Vector3(0,0,25)
	g.yaw=PI
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	var fallback:bool=g.player_dash.direction.z>0.99
	var duration:float=g.player_dash.active_left
	key(KEY_SHIFT,true,true)
	fallback=fallback and g.player_dash.active_left==duration
	g._process(0.7)
	fallback=fallback and absf(g.player.position.z-27.16)<0.02
	ready_again(g)
	g.yaw=0.0
	g.player.position=Vector3(2.5,0,g.DOOR_Z+1.1)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	g._process(0.24)
	var wall:bool=g.player.position.z>=g.DOOR_Z+0.30
	ready_again(g)
	g.yaw=-PI*0.5
	var car:Rect2=g.cars[1].footprint.grow(0.30)
	g.player.position=Vector3(car.position.x-1.0,0,car.get_center().y)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	g._process(0.24)
	var vehicle:bool=g.player.position.x<car.position.x and g.player.position.x>car.position.x-0.25
	ready_again(g)
	g.yaw=-PI*0.5
	g.player.position=Vector3(10.65,0,19.25)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	g._process(0.26)
	var divider:bool=g.player.position.x<g.ROUTE_DIVIDER.position.x and g.player.position.x>10.75
	ready_again(g)
	g.player.position=Vector3(0,0,26)
	g.speed_boost_left=3.0
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	g._process(0.05)
	var active:bool=g.player_dash.active_left>0.0
	var stopped:Vector3=g.player.position
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	var paused_clean:bool=paused and g.player_dash.active_left==0.0 and g.player_dash.cooldown_left>0.0
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	g._process(0.05)
	var after_resume:bool=not paused and g.player.position.is_equal_approx(stopped) and g.speed_boost_left>2.8
	var next=(load("res://levels/service_lot.tscn") as PackedScene).instantiate()
	root.add_child(next)
	next.set_process(false)
	var fresh:bool=next.player_dash.active_left==0.0 and next.player_dash.cooldown_left==0.0
	var results:Array[bool]=[separate,shoulder,overhead,fallback,wall,vehicle,divider,active,paused_clean,after_resume,fresh]
	print("PLAYER_DASH [layout,shoulder,overhead,shift,wall,car,divider,active,pause,resume+boost,fresh]= ",results," pos=",g.player.position)
	quit(0 if not results.has(false) else 1)
