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

func run() -> void:
	root.size=Vector2i(1560,720)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	g.intro_playing = false
	g.set_process(false)
	var m = g.riverfront_mission
	expect(m.phase() == 0 and m.card.visible, "Initial tag not ready")
	var y := InputEventKey.new()
	y.pressed=true
	y.keycode=KEY_Y
	root.push_input(y,true)
	expect(m.phase() == 0, "Remote Y succeeded")
	aim(g,m.RETURN)
	root.push_input(y,true)
	expect(m.phase() == 0, "Return accepted before pickup")
	aim(g,m.TARGET)
	expect(m.shown, "R4 pickup prompt not visible")
	g.map_boxes.append(AABB(Vector3(-13.30,0,209.61),Vector3(0.50,3,0.18)))
	root.push_input(y,true)
	expect(m.phase() == 0 and not m.shown, "Y accepted through a wall")
	g.map_boxes.pop_back()
	m.update_prompt()
	var press := InputEventScreenTouch.new()
	press.pressed=true
	press.index=4
	press.position=m.hit_rect.get_center()
	root.push_input(press,true)
	press.canceled=true
	press.pressed=false
	root.push_input(press,true)
	expect(m.phase() == 0, "Canceled touch picked up tag")
	root.push_input(y,true)
	expect(m.phase() == 1 and not m.card.visible, "Keyboard pickup failed")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	m=g.riverfront_mission
	expect(m.phase() == 1 and not m.card.visible, "Carrying lost on scene reload")
	aim(g,m.RETURN)
	expect(m.shown, "Return prompt not visible")
	var pad := InputEventJoypadButton.new()
	pad.pressed=true
	pad.button_index=JOY_BUTTON_Y
	root.push_input(pad,true)
	expect(m.phase() == 2 and not m.shown, "Pad did not file tag")
	root.push_input(pad,true)
	expect(m.phase() == 2, "Duplicate filing changed state")
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	expect(current_scene.riverfront_mission.phase()==0, "Title Play did not reset mission")
	if problems == 0:
		print("PASS riverfront mission")
	quit(problems)
