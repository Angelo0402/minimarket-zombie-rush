extends SceneTree
const TAG:=Vector2(-21.15,26.72)
const RETURN:=Vector2(-9.45,14.9)

func _initialize()->void:
	call_deferred("run")

func steer(g:Node,goal:Vector2)->bool:
	var touch:=InputEventScreenTouch.new()
	touch.index=27
	touch.position=root.get_visible_rect().size*Vector2(0.24,0.53)
	touch.pressed=true
	g._input(touch)
	var settled:=false
	for i in range(500):
		var pos:Vector3=g.player.position
		var d:=goal-Vector2(pos.x,pos.z)
		if d.length()<0.18:
			settled=true
			break
		var drag:=InputEventScreenDrag.new()
		drag.index=touch.index
		drag.position=touch.position+d.normalized()*83.0
		g._input(drag)
		g._process(1.0/60.0)
	touch.pressed=false
	g._input(touch)
	if not settled:
		print("TAG_ROUTE_WAYPOINT_FAILED goal=",goal," at=",g.player.position)
	return settled

func level()->Node:
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	for actor in g.wave_actors:
		actor.free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	return g

func test_camera(top:bool)->bool:
	var g:=level()
	g.set_camera_mode(top)
	var loop:=true
	for point in [Vector2(0,12.4),Vector2(-8.7,12.4),RETURN,Vector2(-11.75,14.7),Vector2(-19.0,14.7),Vector2(-19.0,26.72),TAG]:
		loop=steer(g,point) and loop
		if point==RETURN:
			await process_frame
			loop=loop and g.money==0
	await process_frame
	await process_frame
	var picked:bool=g.lost_supply_tag.carrying() and not g.lost_supply_tag.tag_marker.visible
	g._process(1.0/60.0)
	var clue:bool=g.hint.text.begins_with("OPTIONAL")
	for point in [Vector2(-18.9,26.72),Vector2(-18.9,14.7),Vector2(-11.75,14.7),RETURN]:
		loop=steer(g,point) and loop
	await process_frame
	await process_frame
	var rewarded:bool=g.money==12 and not g.lost_supply_tag.carrying()
	g.lost_supply_tag._process(0.0)
	var once:bool=g.money==12 and not g.lost_supply_tag.is_processing()
	var camera:bool=g.camera.projection==(Camera3D.PROJECTION_ORTHOGONAL if top else Camera3D.PROJECTION_PERSPECTIVE)
	print("LOST_TAG_ROUTE top=",top," walk=",loop," picked=",picked," hint=",clue," reward=",rewarded," once=",once," camera=",camera)
	g.free()
	return loop and picked and clue and rewarded and once and camera

func run()->void:
	var rear:bool=await test_camera(false)
	var top:bool=await test_camera(true)
	var fresh:=level()
	var reset:bool=fresh.money==0 and fresh.lost_supply_tag.tag_marker.visible and fresh.lost_supply_tag.phase==fresh.lost_supply_tag.Phase.LOST
	fresh.wave_cleared=true
	fresh.player.position=Vector3(fresh.EXIT_X,0,fresh.EXIT_Z)
	fresh.process_wave(1.0/60.0)
	await create_timer(0.1).timeout
	var next:=current_scene
	var optional:bool=is_instance_valid(next) and next.district==2 and not is_instance_valid(next.lost_supply_tag) and next.money==0
	print("LOST_TAG ok=",rear and top and reset and optional," fresh=",reset," optional_gate=",optional)
	quit(0 if rear and top and reset and optional else 1)
