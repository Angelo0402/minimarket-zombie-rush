extends SceneTree
## Real gameplay: title -> district 1 street, walk forward, dash, stop.
## Frames for GIF proof of walk/run cycle. No fixtures.
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/loco_%03d.png"%[dir,frame_no])
	frame_no+=1
func _initialize()->void:
	root.size=Vector2i(1170,540)
	var out:=OS.get_cmdline_user_args()
	if out.size()>0: dir=out[0]
	call_deferred("run")
func run()->void:
	var title:Node=(load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene=title
	await process_frame
	title.play.pressed.emit()
	var g:Node=null
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health=100
	Engine.time_scale=0.30
	g.player.position=Vector3(-7.0,0,19.5)
	g.yaw=-1.35; g.pitch=-0.34; g.move_camera()
	var start:Vector3=g.player.position
	for i in range(10):
		await process_frame; shot()
	g.stick=Vector2(0,-1)
	for i in range(170):
		if i==120:
			g.player_dash.start(g,Vector3(1,0,0))
		await process_frame; shot()
	g.stick=Vector2.ZERO
	for i in range(35):
		await process_frame; shot()
	var moved:=start.distance_to(g.player.position)
	print("CAPTURE moved=",moved," frames=",frame_no," blend=",g.player.get_meta("loco_blend",-1))
	var ok:=moved>2.0 and frame_no>200
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
