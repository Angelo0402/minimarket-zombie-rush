extends SceneTree
var dir:="/tmp/menu-music-frames"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/frame_%02d.png"%[dir,frame_no])
	frame_no+=1
func _initialize()->void:
	root.size=Vector2i(1170,540)
	var args:=OS.get_cmdline_user_args()
	if args.size()>0: dir=args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	call_deferred("run")
func run()->void:
	var title:Node=(load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene=title
	for i in range(12):
		await process_frame
	shot()
	var music_ok:bool=is_instance_valid(title.music) and title.music.playing and title.music.stream is AudioStreamWAV and title.music.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD
	var buttons_ok:bool=title.play.tooltip_text=="PLAY" and title.settings_button.tooltip_text=="SETTINGS" and title.multiplayer_button.tooltip_text=="MULTIPLAYER" and title.play.size.x>200 and title.play.size.y>40
	title.settings_button.pressed.emit()
	for i in range(8):
		await process_frame
	shot()
	var settings_ok:bool=title.settings_wrap.visible and title.settings.music_slider.value>=0.0
	title.settings.music_slider.value=0.35
	await process_frame
	var volume_ok:bool=absf(title.music.volume_db-linear_to_db(0.35))<0.2
	title.settings.back_requested.emit()
	for i in range(6):
		await process_frame
	title.play.pressed.emit()
	var game:Node=null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			game=current_scene
			break
		await process_frame
	if not is_instance_valid(game):
		print("MENU MUSIC CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(1200):
		if not game.intro_playing:
			break
		await process_frame
	for i in range(36):
		await process_frame
		if i%3==0:
			shot()
	print("MENU MUSIC music=",music_ok," buttons=",buttons_ok," settings=",settings_ok," volume=",volume_ok," frames=",frame_no," health=",game.health," grenades=",game.grenades)
	var ok:bool=music_ok and buttons_ok and settings_ok and volume_ok and frame_no>=12
	print("MENU MUSIC CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
