extends SceneTree

func _initialize()->void:
	call_deferred("run")

func fail(reason:String)->void:
	push_error(reason)
	quit(1)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game=current_scene
	while game.intro_playing: await process_frame
	var panel=game.pause_panel
	var old=weakref(game)
	set_meta("run_checkpoint",{"money":321})
	panel.start_button.pressed.emit()
	if not paused or not panel.menu_button.is_visible_in_tree(): fail("START failed"); return
	panel.menu_button.pressed.emit()
	if not panel.stay_button.is_visible_in_tree() or not paused: fail("Missing confirmation"); return
	panel.stay_button.pressed.emit()
	if not paused or current_scene!=game or not panel.resume_button.is_visible_in_tree() or get_meta("run_checkpoint").money!=321: fail("Cancel changed run"); return
	panel.menu_button.pressed.emit()
	panel.leave_button.pressed.emit()
	await scene_changed
	if paused or current_scene.scene_file_path!="res://menu/title.tscn" or old.get_ref()!=null or has_meta("run_checkpoint"): fail("Exit failed"); return
	current_scene.play.pressed.emit()
	await scene_changed
	if current_scene.wave!=1 or current_scene.money==321 or paused: fail("Second run inherited state"); return
	print("PASS Title -> Play -> START -> Back -> Cancel -> Back -> Leave -> Title -> fresh Play")
	quit()
