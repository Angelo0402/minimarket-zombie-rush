extends SceneTree
## Connected D1 exterior route; native touch reaches both areas without teleporting.
## Wave enemies are removed for the reference pictures, then the real pursuit limit is checked separately.
var g
var checks:Dictionary={}
var output_dir:=""
var mode:=""
const STEP:=1.0/30.0

func _initialize()->void: call_deferred("run")
func touch(i:int,p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=down
	root.push_input(e,true)
func drag(i:int,p:Vector2,offset:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=i
	e.position=p
	e.relative=offset
	root.push_input(e,true)
func key(k:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)
func gamepad(k:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=k
		e.pressed=down
		e.pressure=1.0 if down else 0.0
		root.push_input(e,true)
func click(b:Control)->void:
	var p:=b.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	motion.global_position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=p
		e.global_position=p
		e.pressed=down
		root.push_input(e,true)
func xz(p:Vector3)->Vector2: return Vector2(p.x,p.z)
func tick(frames:int)->void:
	for i in range(frames):
		if is_instance_valid(g) and not paused:
			g._process(STEP)
		await process_frame
func steer(to:Vector2,real_frames:=false)->bool:
	var left:=root.get_visible_rect().size*Vector2(0.22,0.56)
	touch(8,left,true)
	for i in range(540):
		var delta:=to-xz(g.player.position)
		if delta.length()<0.16: break
		var relative:Vector3=Vector3(delta.x,0,delta.y) if g.top_down else Basis(Vector3.UP,-g.yaw)*Vector3(delta.x,0,delta.y)
		drag(8,left+xz(relative).normalized()*95.0,Vector2.ZERO)
		g._process(STEP)
		if real_frames: await process_frame
	touch(8,left,false)
	return xz(g.player.position).distance_to(to)<0.16
func shot_free()->Array:
	return [g.pistol_ammo,g.rifle_ammo,g.grenades,g.money,g.shoot_touch,g.touch_id,g.look_id,g.shots_in_flight.size()]
func motif_words()->Array[String]:
	var words:Array[String]=[]
	for n in g.find_children("*","Label3D",true,false):
		if n is Label3D: words.append(n.text)
	return words
func pocket_has_no_legacy_tower_mesh()->bool:
	var pocket:=AABB(Vector3(-22,0,194),Vector3(44,40,41))
	for area in ["ArcadiaIntersection","DowntownMorning"]:
		for n in g.get_node(area).get_children():
			if not n is MultiMeshInstance3D or not String(n.name).begins_with("Arc_sky_"):
				continue
			for i in n.multimesh.instance_count:
				var shape:Transform3D=n.global_transform*n.multimesh.get_instance_transform(i)
				if pocket.intersects(shape*AABB(Vector3(-0.5,-0.5,-0.5),Vector3.ONE)):
					return false
	return true

func snap(name:String)->void:
	if DisplayServer.get_name()=="headless" or output_dir.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output_dir.path_join(name+".png"))
func finish()->void:
	var success:=not checks.values().has(false)
	print("EXPANSION_QA ",JSON.stringify(checks))
	quit(0 if success else 1)

func route(points:Array[Vector2])->bool:
	for p in points:
		if not await steer(p):
			print("PATH_BLOCK p=",p," actual=",g.player.position)
			return false
	return true
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): output_dir=args[0]
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	await process_frame
	var title:=current_scene
	checks["original_title"]=is_instance_valid(title) and title.play.is_visible_in_tree()
	Engine.time_scale=6.0
	click(title.play)
	for i in range(360):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			break
		await process_frame
	g=current_scene
	checks["launch_district_one"]=is_instance_valid(g) and g.get("district")==1
	if not checks.launch_district_one:
		finish()
		return
	for i in range(600):
		if not g.intro_playing:
			break
		await process_frame
	Engine.time_scale=1.0
	g.set_process(false)
	checks["original_intro_spawn_and_gate"]=not g.intro_playing and g.player.position.distance_to(Vector3(0,0,16.1))<0.005 and g.exit_position().distance_to(Vector3(14.08,0,17.05))<0.005
	g.set_camera_mode(false)
	g.yaw=PI
	g.pitch=-0.025
	for a in g.wave_actors:
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.0
	checks["original_native_link_to_mercer"]=await route([Vector2(0,25.25),Vector2(10.65,28.7),Vector2(10.65,38.0),Vector2(10.65,48.65),Vector2(3.7,51.60),Vector2(3.7,60.0)])
	checks["new_facade_blocks_flank"]=not await steer(Vector2(5.0,66.0)) and g.player.position.z<62.6
	checks["opening_connects_to_station"]=await route([Vector2(3.7,60.0),Vector2(0,60.0),Vector2(0,65.8),Vector2(0,69.2)])
	await tick(3)
	checks["station_zone_engaged"]=g.get_meta("day_exterior_zone",0)==1 and g.get_node("DayExteriorLight").zone==1
	await snap("01_sunrise_station")
	var camera_action:Vector2=g.pause_panel.mic_button.get_global_rect().get_center()
	touch(7,camera_action,true)
	touch(7,camera_action,false)
	checks["mic_tap_keeps_zone"]=not g.top_down and g.get_meta("day_exterior_zone",0)==1
	checks["native_station_to_city"]=await route([Vector2(0,99.0),Vector2(0,108.7),Vector2(0,116.0)])
	await tick(3)
	checks["city_zone_engaged"]=g.get_meta("day_exterior_zone",0)==2 and g.get_node("DayExteriorLight").zone==2
	touch(7,camera_action,true)
	touch(7,camera_action,false)
	g.yaw=PI
	g.move_camera()
	await snap("02_arcadia_intersection")
	checks["city_can_walk_farther"]=await route([Vector2(0,124.0),Vector2(0,132.0)])
	checks["lane_is_not_new_campaign"]=g.district==1 and g.wave==1 and not g.changing_map and g.pistol_ammo==12
	checks["native_route_from_downtown_to_quay"]=await route([Vector2(0,156),Vector2(0,191),Vector2(0,197),Vector2(0,222),Vector2(0,232)])
	checks["pocket_has_no_legacy_tower_mesh"]=pocket_has_no_legacy_tower_mesh()
	checks["riverfront_zone_engaged"]=g.get_meta("day_exterior_zone",0)==4 and g.has_node("DayRiverfront")
	checks["northern_apron_ends_in_real_boundary"]=not await steer(Vector2(0,237)) and g.player.position.z>=233 and g.player.position.z<235
	await snap("03_riverfront_shoulder")
	touch(7,camera_action,true)
	touch(7,camera_action,false)
	checks["quay_mic_tap_shoulder"]=not g.top_down and g.get_meta("day_exterior_zone",0)==4
	checks["native_shoulder_quay_return_leg"]=await route([Vector2(0,232),Vector2(-17.8,232),Vector2(-17.8,221),Vector2(-17.8,198),Vector2(-3.5,198)])
	checks["wayfinding_signs_present"]=motif_words().has("R4 RIVER TRANSIT") and motif_words().has("TO DOWNTOWN")
	await snap("04_riverfront_shoulder2")
	checks["native_shoulder_return_to_downtown"]=await route([Vector2(0,195),Vector2(0,182)]) and g.get_meta("day_exterior_zone",0)==3
	checks["two_way_return_restores_night"]=await route([Vector2(0,116.0),Vector2(0,108.7),Vector2(0,99.0),Vector2(0,76.0),Vector2(0,65.8),Vector2(0,60.0)]) and g.get_meta("day_exterior_zone",0)==0
	await tick(4)
	checks["original_night_lighting_actually_restored"]=g.get_node("DayExteriorLight").zone==0
	g.spawn_wave_actor("walker",Vector3(0,0,60.6),90)
	var walker:Node3D=g.wave_actors.back()
	for i in range(40):
		g.step_around_cars(walker,Vector3(0,0,1),0.15)
	checks["pursuit_keeps_day_areas_empty"]=walker.position.z<=61.451
	checks["original_campaign_exit_not_replaced"]=g.exit_position().distance_to(Vector3(14.08,0,17.05))<0.005 and g.gate_message.text=="EXIT  •  3 WAVES"
	finish()
