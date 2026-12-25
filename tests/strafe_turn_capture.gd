extends SceneTree
## Capture fast strafe and turn-in-place. Frames go to argv[0].

var dir := "/tmp/strafe_frames"
var frame_no := 0

func _initialize() -> void:
	root.size = Vector2i(960, 540)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.set_process(false)
	_hide_ui(g)
	g.player.position = Vector3(0.0, 0.0, 18.0)
	g.yaw = 0.0
	g.player.rotation.y = 0.0
	g.pitch = -0.08
	var cam := Camera3D.new()
	cam.fov = 48
	cam.current = true
	g.add_child(cam)
	# Idle
	for i in 12:
		_tick(g, Vector2.ZERO)
		_follow(cam, g)
		await _shot()
	# Fast strafe right, then left
	for i in 28:
		_tick(g, Vector2(1, 0))
		_follow(cam, g)
		await _shot()
	for i in 8:
		_tick(g, Vector2.ZERO)
		_follow(cam, g)
		await _shot()
	for i in 28:
		_tick(g, Vector2(-1, 0))
		_follow(cam, g)
		await _shot()
	for i in 8:
		_tick(g, Vector2.ZERO)
		_follow(cam, g)
		await _shot()
	# Turn in place: rotate look while standing
	for i in 24:
		g.yaw = lerpf(0.0, PI * 0.5, float(i + 1) / 24.0)
		_tick(g, Vector2.ZERO)
		_follow(cam, g)
		await _shot()
	for i in 10:
		_tick(g, Vector2.ZERO)
		_follow(cam, g)
		await _shot()
	print("STRAFE_TURN_CAPTURE frames=", frame_no, " dir=", dir)
	quit(0)

func _tick(g: Node, stick: Vector2) -> void:
	g.stick = stick
	g.touch_id = 0 if stick != Vector2.ZERO else -1
	g._process(1.0 / 30.0)

func _follow(cam: Camera3D, g: Node) -> void:
	var p: Vector3 = g.player.position
	cam.global_position = p + Vector3(-2.25, 1.08, 1.95)
	cam.look_at(p + Vector3(0, 0.74, 0), Vector3.UP)

func _shot() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/frame_%03d.png" % [dir, frame_no])
		frame_no += 1

func _hide_ui(g: Node) -> void:
	for node in g.find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	for node in g.find_children("*", "Control", true, false):
		(node as Control).visible = false
