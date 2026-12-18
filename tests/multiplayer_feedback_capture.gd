extends SceneTree
var dir := "/tmp/multiplayer-feedback-frames"
var frame_no := 0

func shot() -> void:
	root.get_texture().get_image().save_png("%s/frame_%02d.png" % [dir, frame_no])
	frame_no += 1

func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	call_deferred("run")

func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	for i in range(12):
		await process_frame
	shot()
	var feedback_node: Node = title.get("feedback")
	var feedback_ok: bool = is_instance_valid(feedback_node) and is_instance_valid(feedback_node.button) and feedback_node.button.visible and feedback_node.button.text == "Feedback"
	if feedback_ok:
		feedback_node.button.pressed.emit()
		for i in range(6):
			await process_frame
		shot()
		feedback_ok = feedback_node.panel.visible and feedback_node.github_issue_url() == "https://github.com/Angelo0402/minimarket-zombie-rush/issues/new"
		feedback_node.button.pressed.emit()
		for i in range(4):
			await process_frame
	var music_ok: bool = is_instance_valid(title.music) and title.music.playing
	title.multiplayer_button.pressed.emit()
	var lobby: Node = null
	for i in range(240):
		if is_instance_valid(current_scene) and current_scene != title and current_scene.get("from_menu") == true:
			lobby = current_scene
			break
		await process_frame
	for i in range(18):
		await process_frame
		if i % 3 == 0:
			shot()
	var multiplayer_ok: bool = is_instance_valid(lobby) and lobby.role == "host" and lobby.session.phase == "lobby" and is_instance_valid(lobby.status_label)
	print("MULTIPLAYER FEEDBACK feedback=", feedback_ok, " music=", music_ok, " multiplayer=", multiplayer_ok, " frames=", frame_no)
	var ok: bool = feedback_ok and music_ok and multiplayer_ok and frame_no >= 6
	print("MULTIPLAYER FEEDBACK CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
