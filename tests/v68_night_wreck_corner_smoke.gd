extends SceneTree
## Controlled initial positions and one brute; retains stock D9 geometry and full event/AI loops.
var checks:Dictionary={}
var out:=""
func _initialize()->void:
	call_deferred("run")

func input_move(v:Vector2)->void:
	var start:=root.get_visible_rect().size*Vector2(.22,.69)
	var finger:=InputEventScreenTouch.new()
	finger.index=0
	finger.position=start
	finger.pressed=true
	root.push_input(finger,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	drag.position=start+v*83.0
	drag.relative=v*83.0
	root.push_input(drag,true)

func snap(name:String)->void:
	if DisplayServer.get_name()=="headless" or out.is_empty():
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))

func run()->void:
	var args:=OS.get_cmdline_user_args()
	out=args[0] if not args.is_empty() else ""
	for covered in [true,false]:
		await trial(covered)
	print("D9_WRECK_CORNER ",JSON.stringify(checks))
	quit(1 if checks.size()!=8 or checks.values().has(false) else 0)

func trial(covered:bool)->void:
	var g=load("res://levels/night_district.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for old:Node3D in g.wave_actors:
		old.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	var car:=Vector3(5.42,0,8.24)
	var shield:=AABB(car-Vector3(.795,0,1.385),Vector3(1.59,.84,2.77))
	g.player.position=car+Vector3(-1.10,0,-.90) if covered else car+Vector3(-2.70,0,-.90)
	var start:Vector3=g.player.position
	var initial:=car+Vector3(-.45,0,-1.68) if covered else start+Vector3(.65,0,-.78)
	g.spawn_wave_actor("brute",initial,0)
	var brute:Node3D=g.wave_actors[0]
	g.set_camera_mode(true)
	g.move_camera()
	var off:=Vector3.UP*.75
	var initial_clear:bool=g.night_combat.sight_clear(g,initial+off,start+off)
	checks["cover_initial" if covered else "open_initial"]=(initial_clear!=covered) and start.distance_to(initial)<1.4 and g.map_boxes.has(shield)
	if covered:
		# Real short touch movement along the wreck's side, then release.
		var world_dir:=Vector3.BACK
		var right:Vector3=g.camera.global_transform.basis.x
		var down:Vector3=-g.camera.global_transform.basis.y
		input_move(Vector2(right.dot(world_dir),down.dot(world_dir)).normalized())
		await process_frame
		var finger:=InputEventScreenTouch.new()
		finger.index=0
		finger.position=root.get_visible_rect().size*Vector2(.22,.69)
		finger.pressed=false
		root.push_input(finger,true)
		await process_frame
		checks.real_touch_moved_with_cover=g.player.position.distance_to(start)>.035 and not g.night_combat.sight_clear(g,brute.position+off,g.player.position+off)
	var prev:Vector3=brute.position
	var hp:int=g.health
	var ok_segment:=true
	var ok_blocked:=true
	var open_hit:=false
	var corner_hit_capture:=false
	var blocked_frames:=0
	var screenshot:=false
	for i in range(110):
		var was_blocked:bool=not g.night_combat.sight_clear(g,brute.position+off,g.player.position+off)
		await process_frame
		ok_segment=ok_segment and shield.intersects_segment(prev+off,brute.position+off)==null
		if was_blocked:
			blocked_frames+=1
			ok_blocked=ok_blocked and g.health==hp
		elif g.health<hp:
			open_hit=true
			if covered and not corner_hit_capture:
				corner_hit_capture=true
				await snap("rounded_corner")
		if not screenshot and ((covered and i==10) or (not covered and g.health<hp)):
			screenshot=true
			await snap("cover" if covered else "open")
		hp=g.health
		prev=brute.position
	print("CASE covered=",covered," blocked_frames=",blocked_frames," hp=",g.health," start=",initial," final=",brute.position," segment_clear=",ok_segment," visible_hit=",open_hit)
	if covered:
		checks.no_segment_cross=ok_segment
		checks.enemy_rounds_corner_and_hits=open_hit and g.health==77
		checks.no_damage_while_occluded=ok_blocked and blocked_frames>=8
	else:
		checks.open_hit_actual_timeline=open_hit and g.health<=77
		checks.open_not_covered=blocked_frames==0
	g.queue_free()
	await process_frame
