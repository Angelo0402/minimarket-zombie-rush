extends SceneTree
func _initialize(): call_deferred("go")
func key(code,p):
 var e:=InputEventKey.new()
 e.physical_keycode=code
 e.keycode=code
 e.pressed=p
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func touch(index:int, point:Vector2,p:bool):
 var e:=InputEventScreenTouch.new()
 e.index=index
 e.position=point
 e.pressed=p
 root.push_input(e,true)
func drag(index:int, point:Vector2):
 var e:=InputEventScreenDrag.new()
 e.index=index
 e.position=point
 root.push_input(e,true)
func ticks(g,n: int,dt:float):
 for i in n: g._process(dt)
func go():
 var g=load("res://main.tscn").instantiate()
 g.wave_mode=true
 g.district=1
 root.add_child(g)
 g.intro_playing=false
 g.set_process(false)
 for a in g.wave_actors: a.queue_free()
 g.wave_actors.clear()
 g.wave_queue.clear()
 var home:=Vector3(0,0,23.0)
 g.player.position=home
 g.yaw=PI
 key(KEY_W,true)
 ticks(g,60,1.0/60)
 var walk:float=g.player.position.distance_to(home)
 g.player.position=home
 key(KEY_CTRL,true)
 ticks(g,60,1.0/60)
 var run:float=g.player.position.distance_to(home)
 assert(g.hero_run_blend>0.9 and g.player_dash.active_left==0.0)
 key(KEY_W,false)
 g.player.position=home
 key(KEY_A,true)
 ticks(g,60,1.0/60)
 var side:float=g.player.position.distance_to(home)
 key(KEY_A,false)
 key(KEY_CTRL,false)
 g.player.position=home
 var left:=root.get_visible_rect().size*Vector2(0.23,0.58)
 touch(7,left,true)
 drag(7,left+Vector2(0,-93))
 ticks(g,30,1.0/30)
 var touch_run:float=g.player.position.distance_to(home)
 assert(g.touch_sprint and g.hero_run_blend>0.9)
 drag(7,left+Vector2(0,-67))
 assert(not g.touch_sprint)
 touch(7,left,false)
 assert(g.touch_id<0 and not g.touch_sprint)
 g.player.position=Vector3(2.5,0,g.DOOR_Z+0.31)
 g.yaw=0
 key(KEY_W,true)
 key(KEY_CTRL,true)
 var phase:float=g.hero_gait_phase
 ticks(g,30,1.0/60.0)
 assert(is_equal_approx(g.player.position.z,g.DOOR_Z+0.31) and is_equal_approx(phase,g.hero_gait_phase) and g.hero_run_blend<0.05)
 key(KEY_W,false)
 key(KEY_CTRL,false)
 g.player.position=home
 g.yaw=PI
 key(KEY_SHIFT,true)
 key(KEY_SHIFT,false)
 assert(is_equal_approx(g.player_dash.active_left,0.18) and is_equal_approx(g.player_dash.cooldown_left,1.35))
 ticks(g,1,0.18)
 assert(is_equal_approx(g.player.position.distance_to(home),2.16))
 print("ACTUAL WALK ",walk," CTRL ",run," STRAFE ",side," TOUCH ",touch_run," DASH ",g.player.position.distance_to(home))
 assert(is_equal_approx(walk,3.75) and is_equal_approx(run,5.25) and is_equal_approx(side,3.75) and is_equal_approx(touch_run,5.25))
 print("SPRINT SMOKE PASS")
 quit()
