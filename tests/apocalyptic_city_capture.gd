extends SceneTree
## Real gameplay capture: Title -> Play, player on the south street facing
## the minimarket with the Apocalyptic City backdrop behind it, moves and
## fires. Frames for the PRUEBA GIF Angelo asked for ("verlo dentro del juego").
var output_dir := "/tmp/city-frames"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	run.call_deferred()

func run() -> void:
	create_timer(40).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game = current_scene
	while game.intro_playing or not is_instance_valid(game.player):
		await physics_frame
	game.player.position = Vector3(0, 0, 27.0)
	game.yaw = 0.0
	game.pitch = 0.06
	game.move_camera()
	var start: Vector3 = game.player.position
	var shots := 0
	for frame in 30:
		game.yaw = sin(float(frame) / 30.0 * PI * 0.7) * 0.35
		game.pitch = 0.06 + sin(float(frame) / 30.0 * PI) * 0.05
		game.move_camera()
		game.stick = Vector2.UP
		if frame % 10 == 4:
			var ammo: int = game.pistol_ammo
			game.fire()
			if game.pistol_ammo < ammo:
				shots += 1
		for tick in 3:
			await physics_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(output_dir.path_join("frame_%03d.png" % frame))
		if error != OK:
			push_error("Could not save city frame: " + str(error))
			quit(1)
			return
	game.stick = Vector2.ZERO
	var moved: bool = game.player.position.distance_to(start) > 0.2
	var city_ok: bool = game.has_node("ApocalypticCityPRUEBA")
	print("CITY_CAPTURE city=", city_ok, " moved=", moved, " shots=", shots, " frames=30")
	quit(0 if city_ok and moved and shots > 0 else 1)
