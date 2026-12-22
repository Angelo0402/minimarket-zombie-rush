extends SceneTree
var g
var t := 0.0
var frame_no := 0
var out := ""
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp/blender-assets-frames"
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("launch")
func launch() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	# Real gameplay: player on the street facing the pickup + streetlight.
	g.player.position = Vector3(7.9, 0, 18.4)
	g.trigger_alarm(2)
	process_frame.connect(run_frame)
func run_frame() -> void:
	t += 1.0 / 30.0
	var car: Node3D = g.cars[2].node
	var d: Vector3 = car.position - g.player.position
	g.yaw = atan2(-d.x, -d.z) + asin(clampf(0.92 / maxf(0.99, Vector2(d.x, d.z).length()), -0.93, 0.93)) + sin(t * 0.9) * 0.22
	g.pitch = 0.10
	g.move_camera()
	if frame_no % 2 == 0:
		root.get_texture().get_image().save_png("%s/%03d.png" % [out, frame_no / 2])
	frame_no += 1
	if t >= 3.2:
		print("BLENDER ASSETS CAPTURE cars=", g.cars.size(), " alarm=", g.alarm_car, " frames=", frame_no / 2)
		quit(0 if g.cars.size() == 4 else 1)
