extends SceneTree
## Real gameplay: title -> district street, strafe right, backpedal,
## forward, GLB zombies approaching (clock from real speed).
## Frames for GIF proof. No fixtures.
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/sb_%03d.png"%[dir,frame_no])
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
	Engine.time_scale=0.45
	g.player.position=Vector3(-3.0,0,19.5)
	g.top_down=false
	g.yaw=-1.35; g.pitch=-0.22; g.move_camera()
	var fwd:Vector3=-g.player.global_transform.basis.z
	g.spawn_wave_actor("walker",g.player.position+fwd*6.5+Vector3(1.5,0,0),0)
	g.spawn_wave_actor("runner",g.player.position+fwd*8.5+Vector3(-1.5,0,0),1)
	for i in range(6):
		await process_frame; shot()
	# Strafe right (aim fixed): legs sideways, hips open.
	var start:Vector3=g.player.position
	g.stick=Vector2(1,0)
	var max_side:=0.0
	for i in range(50):
		await process_frame; shot()
		max_side=maxf(max_side,float(g.player.get_meta("loco_side",0.0)))
	var strafe_moved:=start.distance_to(g.player.position)
	# Backpedal away from the zombies.
	start=g.player.position
	g.stick=Vector2(0,1)
	var min_fwd:=0.0
	for i in range(50):
		await process_frame; shot()
		min_fwd=minf(min_fwd,float(g.player.get_meta("loco_fwd",0.0)))
		g.health=100
	var back_moved:=start.distance_to(g.player.position)
	# Forward again toward them.
	start=g.player.position
	g.stick=Vector2(0,-1)
	var max_fwd:=0.0
	for i in range(40):
		await process_frame; shot()
		max_fwd=maxf(max_fwd,float(g.player.get_meta("loco_fwd",0.0)))
		g.health=100
	var fwd_moved:=start.distance_to(g.player.position)
	g.stick=Vector2.ZERO
	for i in range(12):
		await process_frame; shot()
	var clock_rates:Array=[]
	for a in g.wave_actors:
		clock_rates.append(snappedf(float(a.get_meta("anim_clock_rate",0.0)),0.01))
	print("CAPTURE strafe_moved=",strafe_moved," max_side=",max_side,
		" back_moved=",back_moved," min_fwd=",min_fwd,
		" fwd_moved=",fwd_moved," max_fwd=",max_fwd,
		" frames=",frame_no," clock_rates=",clock_rates)
	var ok:=strafe_moved>0.4 and back_moved>0.4 and fwd_moved>0.4 \
		and max_side>0.8 and min_fwd<-0.8 and max_fwd>0.8 and frame_no>140
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
