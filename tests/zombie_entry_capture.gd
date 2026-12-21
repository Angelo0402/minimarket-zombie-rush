extends SceneTree
## Real gameplay capture: main.tscn district 1, zombies enter ground/door/window
## at new smaller scale next to player. PRUEBA.
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/ze_%03d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(960, 444)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")
func run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g: Node = current_scene
	for i in range(20): await process_frame
	g.health = 100
	# Street view toward minimarket door/windows + ground entries.
	g.player.position = Vector3(0.0, 0, 16.5)
	g.yaw = 0.0
	g.pitch = -0.22
	g.move_camera()
	# Force one of each entry kind through real spawn path.
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.entry_cursor = 3 # ground
	g.spawn_at_entry("walker", 0)
	g.entry_cursor = 0 # door
	g.spawn_at_entry("walker", 1)
	g.entry_cursor = 2 # window
	g.spawn_at_entry("runner", 2)
	Engine.time_scale = 0.7
	for i in range(150):
		await process_frame
		if i % 2 == 0: shot()
	# Walk toward them so scale vs player reads on screen.
	g.stick = Vector2(0, -0.6)
	for i in range(50):
		await process_frame
		if i % 2 == 0: shot()
	g.stick = Vector2.ZERO
	print("CAPTURE frames=", frame_no, " actors=", g.wave_actors.size())
	print("CAPTURE RESULT ", "PASS" if frame_no > 80 and g.wave_actors.size() >= 3 else "FAIL")
	quit(0 if frame_no > 80 else 1)
