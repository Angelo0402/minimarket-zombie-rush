extends SceneTree
## Bloque5 Arte real gameplay capture: title PLAY -> district street,
## shoulder only, clean HD HUD (MIC, red bar, no heart/CAMERA), zombies
## approach, mic mute toggles, pistol fire. No fixtures. Xvfb:
## godot --path . --script res://tests/arte_b5_capture.gd -- <outdir>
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
	title.play.pressed.emit()
	var g:Node=null
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("ARTE B5 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health=100
	Engine.time_scale=0.40
	g.player.position=Vector3(-7.0,0,19.5)
	g.set_camera_mode(true) # must stay shoulder: top-down deleted
	var shoulder:bool=g.top_down==false
	g.yaw=-1.35; g.pitch=-0.05; g.move_camera()
	var fwd:Vector3=-g.player.global_transform.basis.z
	var side:Vector3=g.player.global_transform.basis.x
	for i in range(6):
		g.spawn_wave_actor("walker",g.player.position+fwd*(5.0+float(i/3)*2.0)+side*(float(i%3)-1.0)*1.6,i)
	for i in range(45):
		await process_frame; shot(); g.health=100
	g.stick=Vector2(0,-1)
	for i in range(40):
		await process_frame; shot(); g.health=100
	g.stick=Vector2.ZERO
	g.pause_panel.toggle_mic()
	var muted:bool=g.pause_panel.mic_button.text=="MUTED"
	for i in range(25):
		await process_frame; shot()
	g.pause_panel.toggle_mic()
	var shots:=0
	for s in range(3):
		g.fire_cd=0.0; g.fire(); shots+=1
		for i in range(14):
			await process_frame; shot()
	Engine.time_scale=1.0
	var ok:bool=shoulder and muted and shots==3 and frame_no>=140 \
		and g.pause_panel.mic_button.text=="MIC" and g.grenades==2
	print("ARTE B5 CAPTURE shoulder=",shoulder," muted=",muted,
		" shots=",shots," grenades=",g.grenades," frames=",frame_no)
	print("ARTE B5 CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
