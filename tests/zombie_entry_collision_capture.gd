extends SceneTree
## Real gameplay capture PRUEBA: main.tscn district 1, runner climbs through
## the open center window pane (never the solid wall), walker pushes the
## door. Frames for GIF evidence of the entry-collision fix.
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/zc_%03d.png" % [dir, frame_no])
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
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	# Street view framing door + right window.
	g.player.position = Vector3(1.9, 0, 15.2)
	g.yaw = 0.10
	g.pitch = -0.16
	g.move_camera()
	g.entry_cursor = 2 # right window
	g.spawn_at_entry("runner", 0)
	g.entry_cursor = 0 # door
	g.spawn_at_entry("walker", 1)
	for i in range(170):
		await process_frame
		if i % 2 == 0: shot()
	print("CAPTURE frames=", frame_no, " actors=", g.wave_actors.size())
	for a in g.wave_actors:
		print("CAPTURE actor ", a.get_meta("kind"), " pos=", a.position,
			" entering=", a.has_meta("entering_through"))
	print("CAPTURE RESULT ", "PASS" if frame_no > 70 else "FAIL")
	quit(0 if frame_no > 70 else 1)
