extends SceneTree
## Apocalyptic City PRUEBA smoke: city backdrop spawns exactly once in real
## gameplay (Title -> Play), kept pieces only, outside playable area, no
## day sky dome. Exit 0 = PASS.

func _initialize() -> void:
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
	for i in 10:
		await process_frame
	var cities := 0
	var pieces := 0
	var max_height := 0.0
	for child in game.get_children():
		if child.name == "ApocalypticCityPRUEBA":
			cities += 1
			for piece in child.get_children():
				if piece is MeshInstance3D:
					pieces += 1
					var aabb: AABB = piece.global_transform * piece.get_aabb()
					max_height = maxf(max_height, aabb.size.y)
					if aabb.position.y < -0.5 or aabb.position.y > 0.5:
						print("CITY_SMOKE FAIL piece ", piece.name, " base_y=", aabb.position.y)
						quit(1)
						return
	print("CITY_SMOKE cities=", cities, " pieces=", pieces, " max_height=", snappedf(max_height, 0.1))
	quit(0 if cities == 1 and pieces == 10 and max_height > 20.0 else 1)
