extends SceneTree
var g
var aid
var checks := {}
func _initialize() -> void:
	call_deferred("run")
func pose(p := Vector3(16,0,217.3), y := -0.66) -> void:
	g.player.position = p
	g.yaw = y
	g.move_camera()
	aid.update_prompt()
func key() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_Y
	e.pressed = true
	root.push_input(e, true)
func pad() -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_Y
	e.pressed = true
	root.push_input(e, true)
func touch(p: Vector2, down: bool, cancel := false, idx := 5) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = p
	e.pressed = down
	e.canceled = cancel
	root.push_input(e, true)
func fresh(hp := 70) -> void:
	if has_meta(aid.CLAIMED):
		remove_meta(aid.CLAIMED)
	g.health = hp
	aid.refresh_stock()
	pose()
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
	root.size = Vector2i(1560,720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	checks.explicit_gate= start_day(g)
	aid = g.riverfront_aid
	g.top_down = false
	fresh(100)
	key()
	checks.full = not aid.shown and not has_meta(aid.CLAIMED)
	fresh()
	print("PROBE ",aid.shown," size ",root.size," screen ",g.camera.unproject_position(aid.TARGET)," target visible ",not g.camera.is_position_behind(aid.TARGET)," chest ",g.chest)
	checks.actionable = aid.shown and aid.stock.text.ends_with("IN STOCK")
	key()
	checks.key = g.health == 90 and not aid.shown and aid.stock.text.ends_with("EMPTY")
	g.health = 65
	key()
	checks.once = g.health == 65
	fresh(93)
	pad()
	checks.pad_and_clamp = g.health == 100 and has_meta(aid.CLAIMED)
	fresh()
	var at: Vector2 = aid.hit_rect.get_center()
	touch(at,true)
	checks.hold = aid.finger == 5 and g.health == 70
	touch(at,false,true)
	checks.cancel = aid.finger == -1 and g.health == 70
	touch(at,true)
	touch(at,false,false,6)
	checks.other_finger = aid.finger == 5 and g.health == 70
	touch(at,false)
	checks.touch = g.health == 90 and g.shoot_touch == -1 and g.look_id == -1
	fresh()
	g.map_boxes.append(AABB(Vector3(16.4,.8,216.3),Vector3(.3,1.0,.7)))
	aid.update_prompt()
	key()
	checks.occluded = not aid.shown and g.health == 70
	g.map_boxes.pop_back()
	pose(Vector3(15.2,0,212),0)
	key()
	checks.far = not aid.shown and g.health == 70
	pose()
	at = aid.hit_rect.get_center()
	touch(at,true)
	paused = true
	aid.update_prompt()
	paused = false
	touch(at,false)
	checks.pause_invalidates_hold = g.health == 70
	pose()
	g.top_down = true
	pose()
	checks.overhead = aid.shown
	print("RIVERFRONT AID ", checks)
	quit(1 if checks.values().has(false) else 0)
