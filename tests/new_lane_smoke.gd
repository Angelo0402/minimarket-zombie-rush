extends SceneTree
func _initialize()->void:
	call_deferred("run")
func steer(g:Node, goal:Vector2)->bool:
	var e:=InputEventScreenTouch.new()
	e.index=21
	e.position=root.get_visible_rect().size*Vector2(0.24,0.56)
	e.pressed=true
	g._input(e)
	for i in range(380):
		var pos:Vector3=g.player.position
		var d:=goal-Vector2(pos.x,pos.z)
		if d.length()<0.18:
			e.pressed=false
			g._input(e)
			return true
		var drag:=InputEventScreenDrag.new()
		drag.index=e.index
		drag.position=e.position+d.normalized()*75.0
		g._input(drag)
		g._process(1.0/60)
	e.pressed=false
	g._input(e)
	return false
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	g.player.position=Vector3(-13,0,14.7)
	g.yaw=0
	for a in g.wave_actors:
		a.free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	var walked:=true
	for p in [Vector2(-19.2,14.7),Vector2(-19.2,28.2),Vector2(-13,28.2)]:
		walked=steer(g,p) and walked
	var wall:bool=g.constrain_move(Vector3(-14,0,21),Vector3(-17,0,21)).x>-15.1
	var bound:bool=g.constrain_move(Vector3(-22,0,21),Vector3(-25,0,21)).x>=-23.201
	var projectile:bool=g.nearest_contact(Vector3(-13,1,21),Vector3(-17,1,21)).kind==1
	var outside:bool=g.constrain_move(Vector3(-13,0,9.8),Vector3(-17,0,9.8)).x>-15.1
	g.player.position=Vector3(-19.2,0,21)
	g.spawn_wave_actor("runner",Vector3(-14,0,21),0)
	var runner:Node3D=g.wave_actors[0]
	for i in range(520):
		g.process_wave(1.0/60)
		if runner.position.x< -15.8:
			break
	var pursuit:bool=runner.position.x< -15.8
	g.wave_actors.clear()
	runner.free()
	g.player.position=Vector3(-15.5,0,21)
	g.spawn_wave_actor("brute",Vector3(-14.5,0,21),0)
	var brute:Node3D=g.wave_actors[0]
	brute.set_meta("attack",0.72)
	var hp:int=g.health
	g.process_wave(0.10)
	var melee:bool=g.health==hp
	var checks: Array[bool]=[walked,wall,bound,projectile,outside,pursuit,melee]
	print("NEW LANE ",checks, " runner_passed=",pursuit)
	quit(1 if checks.has(false) else 0)
