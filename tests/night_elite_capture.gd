extends SceneTree
## Positions only the player/camera after observing the actual #20 release in engine.
func _initialize()->void: call_deferred("run")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var out:=args[0]
	var sequence:=args[1] if args.size()>1 else ""
	if not sequence.is_empty():
		await storefront_sequence(sequence)
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	await process_frame
	var g:Node3D=current_scene
	g.set_process(false)
	var elite:Node3D
	for i in range(6000):
		g._process(1.0/60.0)
		for a:Node3D in g.wave_actors:
			if a.get_meta("night_elite",false):
				elite=a
				break
		if is_instance_valid(elite): break
		if i%13==12:
			for a:Node3D in g.wave_actors.duplicate():
				g.hit_wave_enemy(a,a.position+Vector3.UP*0.9,40)
		if i%60==0: await process_frame
	assert(is_instance_valid(elite) and elite.get_meta("night_spawn_ordinal")==20)
	var hero_site:Vector3=g.player.position
	for offset in [Vector3(0,0,3.3),Vector3(0,0,-3.3),Vector3(3.3,0,0),Vector3(-3.3,0,0)]:
		var p:Vector3=elite.position+offset
		var rear:Vector3=p+(p-elite.position).normalized()*2.5
		if p.distance_to(g.constrain_move(p,p))<0.04 and g.night_combat.sight_clear(g,p+Vector3.UP,elite.position+Vector3.UP) and g.night_combat.sight_clear(g,p+Vector3.UP,rear+Vector3.UP):
			hero_site=p
			break
	g.player.position=hero_site
	var target:Vector3=elite.position-hero_site
	g.yaw=atan2(-target.x,-target.z)
	g.pitch=-0.023
	g.set_camera_mode(false)
	g.move_camera()
	elite.rotation.y=atan2(-target.x,-target.z)
	for n in range(8): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out)==OK)
	print("NIGHT_ELITE_RENDER actual ordinal=",elite.get_meta("night_spawn_ordinal")," hp=",elite.get_meta("hp")," game-combat shot with staged camera")
	if not sequence.is_empty():
		for a:Node3D in g.wave_actors.duplicate():
			if a!=elite:
				g.wave_actors.erase(a)
				a.queue_free()
		g.wave_queue.clear()
		g.wave_delay=-1.0
		for i in range(30):
			g.process_wave(1.0/12.0)
			g.move_camera()
			await save_frame(sequence,12+i)
		print("NIGHT_ELITE_SEQUENCE 42 actual engine frames")
	quit()

func storefront_sequence(folder:String)->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g:Node3D=current_scene
	g.set_process(false)
	g.intro_playing=false
	g.banner.hide()
	for a:Node3D in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.player.position=Vector3(-1.9,0,19.1)
	g.yaw=0.15
	g.pitch=-0.024
	g.set_camera_mode(false)
	for i in range(12):
		g.yaw=0.15+float(i)*0.005
		g.move_camera()
		await save_frame(folder,i)

func save_frame(folder:String,index:int)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join("%03d.png"%index))==OK)
