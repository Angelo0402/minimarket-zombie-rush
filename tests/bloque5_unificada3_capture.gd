extends SceneTree
## Bloque5 unificada3 real gameplay capture: title PLAY -> district street,
## CC0 props exterior, zombie variety approaching, strafe, pistol fire.
## No fixtures. Non-headless (Xvfb):
## godot --path . --script res://tests/bloque5_unificada3_capture.gd -- <outdir>
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/b5_%03d.png"%[dir,frame_no])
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
	var mp_ok:bool=is_instance_valid(title.multiplayer_button) and title.multiplayer_button.text=="MULTIPLAYER (LAN)"
	title.play.pressed.emit()
	var g:Node=null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("BLOQUE5 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health=100
	Engine.time_scale=0.45
	g.set_camera_mode(false) # shoulder third-person
	# Exterior acera noche con props CC0 (barriles/cajas/basura).
	g.player.position=Vector3(0.0,0,7.6)
	g.yaw=PI-0.25; g.pitch=-0.08; g.move_camera()
	var kinds=["walker","walker","walker","runner","brute","walker"]
	for i in range(kinds.size()):
		g.spawn_wave_actor(kinds[i],Vector3(-3.4+float(i)*1.3,0,14.6+float(i%2)*1.6),i)
	for i in range(55):
		var t:=float(i)/55.0
		g.player.position=Vector3(lerpf(0.0,-2.3,t),0,lerpf(7.6,12.2,t))
		g.yaw=lerpf(PI-0.25,PI+0.30,t)
		g.move_camera()
		g.health=100
		await process_frame; shot()
	# Strafe aim fijo + disparo real x3.
	g.stick=Vector2(1,0)
	for i in range(35):
		await process_frame; shot(); g.health=100
	g.stick=Vector2.ZERO
	var shots:=0
	for s in range(3):
		g.fire_cd=0.0; g.fire(); shots+=1
		for i in range(14):
			await process_frame; shot(); g.health=100
	var props:Node=g.get_node_or_null("Cc0Props")
	var count:int=props.get_child_count() if props else 0
	var models:=[]
	for a in g.wave_actors:
		if is_instance_valid(a):
			var m:=str(a.get_meta("glb_model",""))
			if m!="" and not models.has(m): models.append(m)
	Engine.time_scale=1.0
	print("BLOQUE5 CAPTURE props=",count," models=",models," mp_lan=",mp_ok," shots=",shots," frames=",frame_no)
	var ok:bool=mp_ok and count>=16 and models.size()>=4 and shots==3 and frame_no>=120
	print("BLOQUE5 CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
