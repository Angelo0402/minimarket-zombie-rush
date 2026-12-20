extends SceneTree
var problems := 0

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		problems += 1

func aim(g, source: Vector3) -> void:
	g.player.position = Vector3(source.x,0,source.z-1.58)
	g.yaw = PI
	g.pitch = -0.03
	g.move_camera()
	g.riverfront_mission.update_prompt()

func start_day(g:Node3D)->bool:
	g.player.position=Vector3(0,0,60.8)
	var e:=InputEventKey.new()
	e.keycode=KEY_E
	e.physical_keycode=KEY_E
	e.pressed=true
	root.push_input(e,true)
	for i in range(54):
		g._process(1.0/60.0)
	return g.day_chapter_active

func run() -> void:
	root.size=Vector2i(1560,720)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	g.intro_playing = false
	g.set_process(false)
	expect(start_day(g), "Day gate failed")
	var m = g.riverfront_mission
	expect(m.phase() == 0 and m.card.visible, "Initial tag not ready")
	var y := InputEventKey.new()
	y.pressed=true
	y.keycode=KEY_Y
	g._input(y)
	expect(m.phase() == 0, "Remote Y succeeded")
	aim(g,m.RETURN)
	g._input(y)
	expect(m.phase() == 0, "Return accepted before pickup")
	aim(g,m.TARGET)
	expect(m.shown, "R4 pickup prompt not visible")
	g.map_boxes.append(AABB(Vector3(-13.30,0,209.61),Vector3(0.50,3,0.18)))
	g._input(y)
	expect(m.phase() == 0 and not m.shown, "Y accepted through a wall")
	g.map_boxes.pop_back()
	m.update_prompt()
	var press := InputEventScreenTouch.new()
	press.pressed=true
	press.index=4
	press.position=m.hit_rect.get_center()
	g._input(press)
	press.canceled=true
	press.pressed=false
	g._input(press)
	expect(m.phase() == 0, "Canceled touch picked up tag")
	g._input(y)
	expect(m.phase() == 1 and not m.card.visible, "Keyboard pickup failed")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	expect(start_day(g), "Day gate after reload failed")
	m=g.riverfront_mission
	expect(m.phase() == 1 and not m.card.visible, "Carrying lost on scene reload")
	aim(g,m.RETURN)
	expect(m.shown, "Return prompt not visible")
	var pad := InputEventJoypadButton.new()
	pad.pressed=true
	pad.button_index=JOY_BUTTON_Y
	g._input(pad)
	expect(m.phase() == 2 and not m.shown, "Pad did not file tag")
	g._input(pad)
	expect(m.phase() == 2, "Duplicate filing changed state")
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	current_scene.intro_playing=false
	current_scene.set_process(false)
	expect(start_day(current_scene), "Day gate after new run failed")
	expect(current_scene.riverfront_mission.phase()==0, "Title Play did not reset mission")
	if problems == 0:
		print("PASS riverfront mission")
	quit(problems)
