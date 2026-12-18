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

func wait_side(day:bool)->bool:
	for i in range(100):
		if g.day_chapter_active==day and not g.chapter_transfer_active:
			return true
		g._process(1./60.)
		if i%12==11:await process_frame
	return false

func snap(n:String)->void:
	if output_dir.is_empty() or DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output_dir.path_join(n+".png"))

func state()->Array:
	return [g.district,g.wave,g.enemies_downed,g.wave_queue.size(),(g.chapter_night_actors if g.day_chapter_active else g.wave_actors).size(),g.money,g.health,g.pistol_ammo,g.rifle_ammo,g.grenades,g.using_rifle,g.top_down]

func run()->void:
	if DisplayServer.get_name()=="headless":
		root.size=Vector2i(1560,720)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	seed(505050)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	g.set_camera_mode(false)
	g.player.position=Vector3(0,0,60)
	g.yaw=PI
	g.pitch=-.028
	g.move_camera(1.)
	var env0:Environment=g.get_world_3d().environment
	var gate0:Vector3=g.exit_position()
	var base_scene:Node=current_scene
	g.money=31
	g.health=65
	g.pistol_ammo=7
	g.rifle_ammo=3
	g.grenades=1
	var bank0:Variant=get_meta("run_checkpoint",{})
	await steer(Vector2(0,68))
	checks.night_touch_stops_without_swap=not g.day_chapter_active and not g.chapter_transfer_active and g.player.position.z<63.5 and g.get_world_3d().environment==env0
	if not output_dir.is_empty():
		await steer(Vector2(0,59.15))
		g.yaw=PI-.13
		g.move_camera(1.)
	await snap("01_night_boundary")
	var saved:Array=state()
	var before_actor_positions:Array=[]
	for a in g.wave_actors:
		before_actor_positions.append(a.position)
	key(KEY_E)
	checks.chapter_curtain_shown_before_day=g.chapter_transfer_active and g.chapter_curtain.visible and not g.day_chapter_active
	await snap("01b_chapter_loading")
	checks.boundary_enters_day=await wait_side(true)
	if not checks.boundary_enters_day:
		print("CHAPTER_QA ",JSON.stringify(checks)," endpoint=",g.player.position)
		quit(1)
		return
	checks.enter_preserves_same_run=state()==saved and current_scene==base_scene
	var day:Environment=g.get_world_3d().environment
	checks.distinct_sky=g.has_node("DayExteriorLight") and day!=env0 and not g.chapter_curtain.visible
	await snap("02_day_sunline")
	g.set_camera_mode(true)
	for z:float in [70.,100.,110.,130.,157.,177.,191.,198.,220.,229.]:
		var ok:=await steer(Vector2(0,z))
		checks["stable_day_"+str(z)]=ok and g.day_chapter_active and not g.chapter_transfer_active and g.get_world_3d().environment==day
	checks.day_riverfront_no_wave_change=state().slice(0,11)==saved.slice(0,11)
	checks.day_frozen_wave_actors=true
	for i in range(g.chapter_night_actors.size()):
		checks.day_frozen_wave_actors=checks.day_frozen_wave_actors and g.chapter_night_actors[i].position==before_actor_positions[i]
	checks.no_active_wave_actors_in_day=g.wave_actors.is_empty() and g.chapter_night_actors.size()==before_actor_positions.size()
	await snap("03_day_riverfront")
	for z:float in [198.,157.,111.,100.,78.,66.]:
		checks["day_return_path_"+str(z)]=await steer(Vector2(0,z))
	await steer(Vector2(0,59))
	checks.day_touch_stops_without_swap=g.day_chapter_active and not g.chapter_transfer_active and g.player.position.z>62.5 and g.get_world_3d().environment==day
	gamepad(JOY_BUTTON_Y)
	checks.boundary_returns_night=await wait_side(false)
	checks.same_run_restored=state().slice(0,11)==saved.slice(0,11) and current_scene==base_scene and g.top_down
	checks.original_night_restored=g.get_world_3d().environment==env0 and not g.has_node("DayExteriorLight") and g.exit_position()==gate0 and get_meta("run_checkpoint",{})==bank0
	if not output_dir.is_empty():
		g.set_camera_mode(false)
		g.yaw=0.0
		g.move_camera(1.)
	await snap("04_night_return")
	var g0= g
	var day_size:int=g.chapter_day_nodes.size()
	var night_boxes:Array=g.map_boxes.duplicate()
	checks.reentry_corridor_accessible=await steer(Vector2(0,60.1))
	var gate_tap:Vector2=g.chapter_button.get_global_rect().get_center()
	touch(9,gate_tap,true)
	touch(9,gate_tap,false)
	checks.reentry_explores_same_day=await wait_side(true)
	checks.no_duplicate_day_layers=day_size==g.chapter_day_nodes.size()
	checks.only_one_day_light=g.find_children("DayExteriorLight","",false,false).size()==1
	gamepad(JOY_BUTTON_Y)
	checks.reentry_returns_same_game=await wait_side(false) and g0==g and g.map_boxes==night_boxes and g.get_world_3d().environment==env0
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	var night9:Environment=g.get_world_3d().environment
	g.player.position=Vector3(0,0,66)
	key(KEY_E)
	checks.real_night_district_never_offers_day=g.district==9 and not g.day_chapter_active and not g.chapter_transfer_active and g.get_world_3d().environment==night9 and not g.has_node("DayExteriorLight")
	print("CHAPTER_QA ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
