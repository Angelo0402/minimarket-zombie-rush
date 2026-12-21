extends SceneTree
func _initialize() -> void:
	call_deferred("run")

# 900: match spawn is inside the minimarket now, first leg exits the door.
func steer(g: Node, goal: Vector2, frames: int=900) -> bool:
	var touch:=InputEventScreenTouch.new()
	touch.index=9
	touch.position=Vector2(122,350)
	touch.pressed=true
	g._input(touch)
	for i in range(frames):
		var p:Vector3=g.player.position
		var delta:=goal-Vector2(p.x,p.z)
		if delta.length()<0.12:
			break
		var drag:=InputEventScreenDrag.new()
		drag.index=9
		drag.position=touch.position+delta.normalized()*75.0
		g._input(drag)
		g._process(1.0/60.0)
	touch.pressed=false
	g._input(touch)
	var done:Vector3=g.player.position
	return Vector2(done.x,done.z).distance_to(goal)<0.12

func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	for actor in g.wave_actors:
		actor.free()
	g.wave_actors.clear()
	g.yaw=0.0
	for point in [Vector2(0,29.5),Vector2(0,23.5),Vector2(10,23.5),Vector2(13.05,23.5),Vector2(13.05,19.0)]:
		if not steer(g,point):
			push_error("Route blocked before "+str(point)+" from "+str(g.player.position))
			quit(1)
			return
	var barrier:bool=not steer(g,Vector2(10.1,19.0),120) and g.player.position.x>11.8
	var route:bool=steer(g,Vector2(13.05,19.0)) and steer(g,Vector2(13.05,11.25)) and steer(g,Vector2(8.2,10.7))
	var wall:bool=not steer(g,Vector2(8.2,7.5),120) and g.player.position.z>g.DOOR_Z
	var door:bool=steer(g,Vector2(0,10.7)) and steer(g,Vector2(0,8.6))
	print("ROUTE route=",route," divider=",barrier," store_wall=",wall," door=",door)
	quit(0 if route and barrier and wall and door else 1)
