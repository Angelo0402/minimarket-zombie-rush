extends SceneTree
## Captures the existing Title -> Play route without changing world or camera.
var output_dir := "user://local_gameplay_capture"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output_dir = args[0]
	DirAccess.make_dir_recursive_absolute(output_dir)
	run.call_deferred()

func run() -> void:
	create_timer(30).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game = current_scene
	while game.intro_playing or not is_instance_valid(game.player):
		await physics_frame
	var start: Vector3 = game.player.position
	var rig: Skeleton3D = game.player.get_node("CharacterSkeleton")
	game.stick = Vector2.UP
	var shots := 0
	for frame in 40:
		if frame % 8 == 0:
			var ammo: int = game.pistol_ammo
			game.fire()
			if game.pistol_ammo < ammo:
				shots += 1
		for tick in 6:
			await physics_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(output_dir.path_join("frame_%03d.png" % frame))
		if error != OK:
			push_error("Could not save gameplay frame: " + str(error))
			quit(1)
			return
	game.stick = Vector2.ZERO
	var moved: bool = game.player.position.distance_to(start) > 0.2
	print("LOCAL_GAMEPLAY_CAPTURE bones=", rig.get_bone_count(), " moved=", moved, " shots=", shots, " frames=40")
	quit(0 if moved and shots > 0 else 1)
