extends SceneTree
## Actual Title -> Multiplayer menu. Select Op Sand in this inspection
## scene's memory only; do not change real user wardrobe/settings.
func _initialize()->void:call_deferred("run")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():quit(1);return
	var path:String=args[0]
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.multiplayer_button.pressed.emit()
	await scene_changed
	var l=current_scene
	# This is the actual live 3D character, not a still in a texture.
	l.my_character="operator_sand"
	l._refresh()
	for i in 35:
		await process_frame
		await RenderingServer.frame_post_draw
	var tex:=root.get_texture().get_image()
	if not tex or tex.is_empty():print("FAIL no viewport image");quit(1);return
	tex.save_png(path)
	print("LOBBY_CAP actual scene=",l.scene_file_path," selected=",l.my_character," slots=",l.lobby_layout.seat_cards.size()," skins=",l.lobby_layout.skin_buttons.size()," image=",tex.get_size())
	quit(0)
