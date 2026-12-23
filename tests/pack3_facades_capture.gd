extends SceneTree
## Real gameplay capture: Title scene main, player walks street past Pack3
## cars + facades, alarm triggered on pickup. Frames to argv[0].
var g
var t := 0.0
var frame_no := 0
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp/pack3-frames"
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("launch")
func launch() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.player.position = Vector3(4.5, 0, 24.5)
	g.trigger_alarm(2)
	process_frame.connect(run_frame)
func run_frame() -> void:
	t += 1.0 / 30.0
	# Walk north toward market, camera shoulder view sweeping facades/cars.
	g.player.position = Vector3(4.5 - t * 0.55, 0, 24.5 - t * 1.15)
	g.yaw = 0.55 + sin(t * 0.55) * 0.38
	g.pitch = 0.16
	g.move_camera()
	if frame_no % 2 == 0:
		root.get_texture().get_image().save_png("%s/%03d.png" % [out, frame_no / 2])
	frame_no += 1
	if t >= 2.8:
		print("PACK3 CAPTURE cars=", g.cars.size(), " alarm=", g.alarm_car,
			" facades=", g.has_node("MuseFacadesPRUEBA"), " frames=", frame_no / 2)
		quit(0 if g.cars.size() == 4 else 1)
