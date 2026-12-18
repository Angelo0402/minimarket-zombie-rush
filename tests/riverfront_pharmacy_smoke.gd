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
func snap(name:String)->void:
	if DisplayServer.get_name()=="headless" or output_dir.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output_dir.path_join(name+".png"))
func finish()->void:
	var success:=not checks.values().has(false)
	print("SUNLINE_QA ",JSON.stringify(checks))
	quit(0 if success else 1)

func route(points:Array[Vector2])->bool:
	for p in points:
		if not await steer(p):
			print("PATH_BLOCK p=",p," actual=",g.player.position)
			return false
	return true
func run()->void:
	var fs:=OS.get_cmdline_user_args()
	if not fs.is_empty(): output_dir=fs[0]
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await process_frame
	g=current_scene
	g.intro_playing=false
	g.set_process(false)
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.0
	g.player.position=Vector3(0,0,60.8)
	key(KEY_E)
	for i in range(54):
		g._process(1.0/60.0)
	checks["pharmacy_exists_only_after_explicit_day_gate"]=g.day_chapter_active and g.has_node("RiverfrontPharmacy")
	var shop:Node3D=g.get_node("RiverfrontPharmacy")
	var roof:Node3D=shop.get_node("PharmacyRoof")
	g.player.position=Vector3(12,0,202.5)
	g.yaw=PI
	g.pitch=-0.04
	g.set_camera_mode(true)
	await tick(2)
	checks["roof_visible_outside_topdown"]=roof.visible
	g.set_camera_mode(false)
	checks["native_shoulder_entrance"]=await route([Vector2(12,207.8),Vector2(15.20,207.8),Vector2(15.20,216.0),Vector2(17,216)])
	await tick(2)
	checks["roof_visible_shoulder"]=roof.visible
	await snap("pharmacy_shoulder")
	g.set_camera_mode(true)
	await tick(2)
	checks["roof_cutaway_inside_topdown"]=not roof.visible
	await snap("pharmacy_topdown")
	checks["rack_is_solid"]=not await steer(Vector2(19.5,216))
	checks["native_topdown_return"]=await route([Vector2(15.20,216),Vector2(15.20,207.8),Vector2(12,207.8),Vector2(12,202.5)])
	await tick(2)
	checks["roof_restored_after_exit"]=roof.visible
	print("RIVERFRONT_PHARMACY_QA ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
