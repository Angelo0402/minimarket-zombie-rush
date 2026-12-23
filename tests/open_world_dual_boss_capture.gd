extends SceneTree
## Real Title -> Play, accelerate QA to round 11; actual spawned actors never replaced.
var dir: String
var frames := 0
func _initialize(): run.call_deferred()
func capture(name:String):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name))
func run():
	dir=OS.get_cmdline_user_args()[0]
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing and is_instance_valid(g.player):break
		await process_frame
	g.set_process(false)
	# Staging skips prior waves but uses the real R11 queue and native spawn selection.
	for a in g.wave_actors.duplicate():a.queue_free()
	g.wave_actors.clear();g.wave_queue.clear()
	seed(187); g.player.position=Vector3(0,0,16)
	g.camera.look_at_from_position(Vector3(0,2.5,16),Vector3(0,1,6),Vector3.UP)
	g.wave=10;g.wave_delay=.01
	g.process_wave(.02)
	var old:Node3D
	var new:Node3D
	for i in 600:
		g.update_horde(1./60.)
		for a in g.wave_actors:
			if a.get_meta("street_boss",false):
				if a.get_meta("custodian_boss",false): new=a
				else: old=a
		if old!=null and new!=null:break
	if not is_instance_valid(old) or not is_instance_valid(new):print("DUAL_CAPTURE missing both");quit(2);return
	if old.get_meta("boss_model_path","")!="res://art/zombies/vinish-brute.glb" or new.get_meta("boss_model_path","")!="res://art/zombies/custodian/custodian_v7.glb":quit(3);return
	print("SPAWN ",old.position," ",new.position); var center:Vector3=(old.position+new.position)*.5
	# Only stage the viewing player in the same open street, not the bosses.
	var z:=maxf(old.position.z,new.position.z)+7.0
	g.player.position=Vector3(4.5,0,20.0)
	var aim_dir:Vector3=center-g.player.position
	g.yaw=atan2(-aim_dir.x,-aim_dir.z)
	g.pitch=-.055
	g.player.rotation.y=g.yaw
	g.move_camera()
	g.health=100;g.horde_delay=99.0
	g.refresh()
	var screenshot_taken:=false
	for i in 240:
		# Both bosses are processed by the native director and may cast their fireballs.
		g.process_wave(1./60.)
		g.move_camera()
		g.refresh()
		if i==115:
			await capture("both_bosses.png")
			screenshot_taken=true
		if i%2==0:
			await capture("frame_%03d.png"%frames)
			frames+=1
		if g.health<=0:break
	print("DUAL_CAPTURE wave=",g.wave," old=",old.get_meta("boss_model_path")," new=",new.get_meta("boss_model_path")," frames=",frames," screenshot=",screenshot_taken," health=",g.health)
	quit(0 if g.wave==11 and screenshot_taken and frames>70 else 1)
