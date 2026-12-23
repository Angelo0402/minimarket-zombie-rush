extends SceneTree
## Title -> Play, actual waves and lift. Dummy driver verifies state, not audibility.
var failures: Array[String] = []
var game

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func music_nodes() -> Array[Node]:
	return root.find_children("GameplayMusic", "AudioStreamPlayer", true, false)

func enter_game() -> void:
	current_scene.play.pressed.emit()
	await scene_changed
	game = current_scene
	for frame in 1000:
		if not game.intro_playing: break
		await process_frame

func clear_round() -> bool:
	for frame in 12000:
		for actor in game.wave_actors.duplicate():
			game.hit_wave_enemy(actor, actor.global_position + Vector3.UP, 99999)
		if game.wave_cleared or game.wave_delay > 0:
			return not game.wave_cleared
		game.process_wave(1.0/30.0)
		if frame % 45 == 0: await process_frame
	return false

func ride() -> bool:
	if not game.tower_lift.request(): return false
	for frame in 400:
		await process_frame
		if not game.tower_lift.riding: return true
	return false

func run() -> void:
	var master := AudioServer.get_bus_index("Master")
	var master_db := AudioServer.get_bus_volume_db(master)
	var master_mute := AudioServer.is_bus_mute(master)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	var title_player: AudioStreamPlayer = current_scene.music
	var title_db := title_player.volume_db
	check(title_player.playing and title_player.stream.resource_path == "res://audio/menu_music.wav" and music_nodes().is_empty(), "Title menu only")
	await enter_game()
	var p := game.get_node_or_null("GameplayMusic") as AudioStreamPlayer
	check(p != null and not is_instance_valid(title_player), "Gameplay music replaces only the outgoing Title scene")
	if p == null:
		quit(1)
		return
	check(p.playing and p.stream is AudioStreamOggVorbis and p.stream.loop and p.stream.get_length() > 0, "Playing a nonempty looping Ogg")
	check(is_equal_approx(p.volume_db, linear_to_db(0.10)) and is_equal_approx(p.volume_db, -20.0), "Requested 10% gain")
	check(is_equal_approx(game.fire_sound.volume_db,-5.0) and is_equal_approx(game.rifle_sound.volume_db,-5.3) and is_equal_approx(game.coin_sound.volume_db,-2.5) and is_equal_approx(game.grenade_sound.volume_db,-3.0), "Gameplay SFX gains unchanged")
	game.pause_panel.toggle_pause()
	await process_frame
	check(paused and not p.can_process() and p.stream_paused, "Pause menu suspends music")
	game.pause_panel.toggle_pause()
	await process_frame
	check(not paused and p.playing and not p.stream_paused, "Resume restores playing stream")
	for r in range(1,4):
		if game.wave != r or not await clear_round():
			check(false, "Advance from round %d" % r)
			break
		game.process_wave(float(game.wave_delay)+0.01)
	check(game.wave == 4 and music_nodes() == [p] and p.playing, "Round 4 retains one music player")
	game.player.position = Vector3(14.5,0,84)
	var up := await ride()
	check(up and game.tower_lift.upstairs and music_nodes() == [p] and p.playing, "Arcade retains one music player")
	game.player.position = Vector3(57.2,0,84)
	var down := await ride()
	check(down and not game.tower_lift.upstairs and music_nodes() == [p] and p.playing, "Return lift retains same playing stream")
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	check(not is_instance_valid(p) and music_nodes().is_empty() and current_scene.music.playing and is_equal_approx(current_scene.music.volume_db,title_db), "Leaving kills gameplay audio and restores Title")
	await enter_game()
	var again := game.get_node_or_null("GameplayMusic") as AudioStreamPlayer
	check(again != null and music_nodes() == [again] and again.playing, "Reentry starts exactly one player")
	check(is_equal_approx(AudioServer.get_bus_volume_db(master),master_db) and AudioServer.is_bus_mute(master) == master_mute, "Master gain and mute unchanged")
	print("GameplayMusic native state: ", "PASS" if failures.is_empty() else str(failures))
	quit(0 if failures.is_empty() else 1)
