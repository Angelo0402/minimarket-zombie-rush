extends SceneTree
## Bloque4 unificada2 real gameplay capture: title PLAY -> district street,
## 10-silhouette CC0 variety approaching, strafe + backpedal gait, pistol
## fire with feel wiring. No fixtures. Non-headless (Xvfb):
## godot --path . --script res://tests/bloque4_unificada2_capture.gd -- <outdir>
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/b4_%03d.png"%[dir,frame_no])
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
	var mp_ok:bool=is_instance_valid(title.multiplayer_button)
	title.play.pressed.emit()
	var g:Node=null
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("BLOQUE4 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health=100
	Engine.time_scale=0.40
	g.player.position=Vector3(-7.0,0,19.5)
	g.set_camera_mode(false) # shoulder third-person, Angelo direction
	g.yaw=-1.35; g.pitch=-0.05; g.move_camera()
	var fwd:Vector3=-g.player.global_transform.basis.z
	var side:Vector3=g.player.global_transform.basis.x
	var kinds=["walker","walker","walker","walker","walker","walker","runner","runner","brute","brute"]
	var before:int=g.wave_actors.size()
	for i in range(kinds.size()):
		var row:=float(i/5)
		var col:=float(i%5)-2.0
		g.spawn_wave_actor(kinds[i],g.player.position+fwd*(4.6+row*2.2)+side*col*1.5,i)
	var models:=[]
	for a in g.wave_actors.slice(before):
		var m:=str(a.get_meta("glb_model",""))
		if m!="" and not models.has(m): models.append(m)
	for i in range(30):
		await process_frame; shot()
	# Strafe right, aim fixed.
	var start:Vector3=g.player.position
	g.stick=Vector2(1,0)
	var max_side:=0.0
	for i in range(40):
		await process_frame; shot()
		max_side=maxf(max_side,float(g.player.get_meta("loco_side",0.0)))
		g.health=100
	var strafe_moved:=start.distance_to(g.player.position)
	# Backpedal.
	start=g.player.position
	g.stick=Vector2(0,1)
	var min_fwd:=0.0
	for i in range(40):
		await process_frame; shot()
		min_fwd=minf(min_fwd,float(g.player.get_meta("loco_fwd",0.0)))
		g.health=100
	var back_moved:=start.distance_to(g.player.position)
	g.stick=Vector2.ZERO
	# Pistol fire x3 through real fire(): feel profile must apply.
	var shots:=0
	for s in range(3):
		g.fire_cd=0.0; g.fire(); shots+=1
		for i in range(14):
			await process_frame; shot()
	var profile:Dictionary=g.muzzle_sprite.profile
	Engine.time_scale=1.0
	print("BLOQUE4 CAPTURE models=",models," mp_button=",mp_ok,
		" strafe=",strafe_moved," max_side=",max_side,
		" back=",back_moved," min_fwd=",min_fwd,
		" shots=",shots," feel_weapon=",profile.get("weapon",""),
		" frames=",frame_no)
	var ok:bool=mp_ok and models.size()>=8 and strafe_moved>0.4 \
		and back_moved>0.4 and max_side>0.8 and min_fwd<-0.8 \
		and shots==3 and str(profile.get("weapon",""))=="pistol" \
		and frame_no>=150
	print("BLOQUE4 CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
