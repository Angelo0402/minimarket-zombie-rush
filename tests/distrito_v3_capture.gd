extends SceneTree
## Real gameplay capture PRUEBA: campaign open_world, Operator walks the
## distrito v3 street toward the minimarket. Frames to argv[0].
var g
var t := 0.0
var frame_no := 0
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp/distrito-v3-frames"
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("launch")
func launch() -> void:
	g = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.player.position = Vector3(2.5, 0, 18)
	process_frame.connect(run_frame)
func run_frame() -> void:
	t += 1.0 / 30.0
	g.player.position = Vector3(2.5 - t * 0.4, 0, 18 + t * 2.2)
	g.yaw = PI + sin(t * 0.5) * 0.25
	g.pitch = 0.18
	g.move_camera()
	if frame_no % 2 == 0:
		root.get_texture().get_image().save_png("%s/%03d.png" % [out, frame_no / 2])
	frame_no += 1
	if t >= 3.2:
		print("DISTRITO CAPTURE distrito=", g.has_node("DistritoV3PRUEBA"),
			" frames=", frame_no / 2)
		quit(0 if g.has_node("DistritoV3PRUEBA") else 1)
