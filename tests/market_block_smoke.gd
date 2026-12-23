extends SceneTree
var checks:Dictionary={}
var g:Node3D

func _initialize()->void:
	call_deferred("run")

func tap(index:int,p:Vector2,on:bool)->void:
	var touch:=InputEventScreenTouch.new()
	touch.index=index
	touch.position=p
	touch.pressed=on
	root.push_input(touch,true)

func walk(goal:Vector2,steps:=410)->bool:
	var anchor:=root.get_visible_rect().size*Vector2(0.23,0.56)
	tap(8,anchor,true)
	for i in range(steps):
		var p:Vector3=g.player.position
		var diff:=goal-Vector2(p.x,p.z)
		if diff.length()<0.13:
			break
		var drag:=InputEventScreenDrag.new()
		drag.index=8
		drag.position=anchor+diff.normalized()*76.0
		root.push_input(drag,true)
		g._process(1.0/60.0)
	tap(8,anchor,false)
	return Vector2(g.player.position.x,g.player.position.z).distance_to(goal)<0.13

func tint_points(route:Array)->bool:
	for p:Vector2 in route:
		if not walk(p):
			print("MARKET_BLOCK blocked ", p," actual ",g.player.position)
			return false
	return true

func area()->void:
	# Half-unit player-center samples; visit only cells connected from live spawn.
	# Collision queries are the actual campaign function, not a bounding-box estimate.
	var whole:=RectangleShape2D.new()
	var added:=0
	var old:=0
	var seen:Dictionary={}
	var queue:Array[Vector2i]=[Vector2i(0,32)]
	seen[queue[0]]=true
	var ptr:=0
	while ptr<queue.size():
		var at:=queue[ptr]
		ptr+=1
		var a:=Vector3(at.x*0.5,0,at.y*0.5)
		if a.z>31.7:
			added+=1
		else:
			old+=1
		for dir:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var near:=at+dir
			if seen.has(near):
				continue
			var p:=Vector3(near.x*0.5,0,near.y*0.5)
			# Later open-world districts must not inflate MarketBlock coverage.
			if p.z > preload("res://levels/market_block_expansion.gd").END_Z:
				continue
			var out:Vector3=g.constrain_move(a,p)
			if out.distance_squared_to(p)>0.002:
				continue
			seen[near]=true
			queue.append(near)
	print("MARKET_BLOCK reach_grid_0.5m BASE_ZONE ~= ",old*0.25," ADDED ~= ",added*0.25)
	checks["reachable_area_more_than_700"]=added>=2800

func shot_cover()->bool:
	var target:Vector3=Vector3(-7.22,0.75,47.6)
	var start:Vector3=Vector3(-7.22,0.75,41.0)
	for boundary:AABB in g.map_boxes:
		if boundary.position.z>40.0 and boundary.intersects_segment(start,target)!=null:
			return true
	return false

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in range(1000):
		if not g.intro_playing:
			break
		await process_frame
	checks["title_play_open_world"]=g.is_open_world_run() and not g.intro_playing
	g.set_process(false)
	g.yaw=0.0
	g.pitch=-0.07
	for actor:Node3D in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=240.0
	checks["original_spawn_unchanged"]=g.player.position.distance_to(Vector3(0,0,16.1))<0.001
	checks["original_gate_unchanged"]=g.exit_position().distance_to(Vector3(14.08,0,17.05))<0.001
	var northeast:=Vector2(10.65,48.65)
	var northwest:=Vector2(-10.65,48.65)
	checks["east_link_and_avenue"]=tint_points([Vector2(0.0,25.4),Vector2(10.65,27.8),Vector2(10.65,37.15),northeast])
	checks["plaza_loop_ne_corner"]=tint_points([Vector2(10.65,51.6),Vector2(3.7,51.6),Vector2(3.7,58.75),Vector2(-3.4,58.75),Vector2(-3.4,52.3)])
	checks["west_link_returns_to_legacy"]=tint_points([Vector2(-3.4,48.65),northwest,Vector2(-10.65,35.8),Vector2(-10.65,28.7),Vector2(0.0,28.7)])
	checks["central_old_facade_solid"]=not walk(Vector2(0.0,35.0),170) and g.player.position.z<33.0
	checks["shoulder_retraces_same_links"]=tint_points([Vector2(0.0,28.7),Vector2(10.65,28.7),Vector2(10.65,38.0),Vector2(10.65,48.65)])
	checks["shot_blocks_on_wreck"]=shot_cover()
	# A spawned production walker must path around the seam rather than stop
	# against the back of the original facades.
	g.player.position=Vector3(9.48,0,42.5)
	g.spawn_wave_actor("walker",Vector3(0,0,29.3),0)
	var w:Node3D=g.wave_actors[0]
	for i in range(1100):
		g.health=100
		g._process(1.0/60.0)
		if w.position.z>36.0:
			break
	checks["walker_routes_through_connector"]=is_instance_valid(w) and w.position.z>36.0
	area()
	var ok:=true
	for k in checks:
		ok=ok and checks[k]
	print("MARKET_BLOCK ",checks," walker=",w.position)
	quit(0 if ok else 1)
