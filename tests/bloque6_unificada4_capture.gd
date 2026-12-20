extends SceneTree
## Bloque6 unificada4 real gameplay capture: title PLAY -> district1,
## mystery crate roll+take, vital perk, electric trap, shoulder forced
## (top-down request ignored), MIC mute toggle, knife + fire feel.
## Money set only to show buys (earn loop is kill $10). Xvfb:
## godot --path . --script res://tests/bloque6_unificada4_capture.gd -- <outdir>
var dir:="/tmp"
var frame_no:=0
var tick_no:=0
var game:Node=null
func shot()->void:
	tick_no+=1
	if tick_no%2!=0:
		return
	root.get_texture().get_image().save_png("%s/b6_%03d.png"%[dir,frame_no])
	frame_no+=1
func _initialize()->void:
	root.size=Vector2i(1170,540)
	var out:=OS.get_cmdline_user_args()
	if out.size()>0: dir=out[0]
	call_deferred("run")
func frames(n:int)->void:
	for i in n:
		await process_frame
		if is_instance_valid(game):
			game.health=game.max_health() # capture stage: no death reset
		shot()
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
		print("BLOQUE6 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	game=g
	g.set_camera_mode(true) # must stay shoulder: top-down deleted (arte b5)
	var shoulder:bool=g.top_down==false
	var loop:Node=g.market_loop
	# Clean stage: wave zombies reaching the player segfault llvmpipe
	# capture at the hit frame (also on pre-integration tree); trap
	# segment respawns one real zombie below.
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.money=200
	g.refresh()
	# 1) mystery crate: approach, roll (beam+roulette), take
	g.player.position=loop.crate.position+Vector3(0.7,0,2.0)
	g.yaw=0.38; g.pitch=-0.10; g.move_camera()
	await frames(18)
	loop.forced_roll="heavy_rifle"
	loop.interact_nearest()
	await frames(90)
	loop.interact_nearest() # take
	await frames(24)
	# 2) vital perk machine
	g.player.position=loop.machines["vital"].position+Vector3(0.5,0,2.2)
	g.yaw=0.0; g.pitch=-0.08; g.move_camera()
	await frames(18)
	g.health=70
	loop.interact_nearest()
	await frames(24)
	# 3) electric trap at the door + zombie in it, MIC toggle, knife, fire
	g.player.position=loop.trap_switch.position+Vector3(0,0,1.2)
	g.yaw=0.35; g.pitch=-0.08; g.move_camera()
	loop.interact_nearest()
	g.player.position=Vector3(0,0,13.2)
	g.yaw=0.0; g.pitch=-0.10; g.move_camera()
	g.spawn_wave_actor("walker",Vector3(0,0,9.03),0)
	await frames(50)
	g.pause_panel.toggle_mic()
	var muted:bool=g.pause_panel.mic_button.text=="MUTED"
	await frames(16)
	g.pause_panel.toggle_mic()
	var knife_before:int=g.knife_whoosh_count
	g.knife_cd=0.0
	g.knife_swing()
	await frames(20)
	var shots:=0
	for s in range(3):
		g.fire_cd=0.0; g.fire(); shots+=1
		await frames(14)
	var props:Node=g.get_node_or_null("Cc0Props")
	var prop_count:int=props.get_child_count() if props else 0
	print("BLOQUE6 CAPTURE mp_lan=",mp_ok," shoulder=",shoulder," muted=",muted,
		" weapon=",g.special_weapon," vital=",g.perks.has("vital"),
		" hp=",g.health,"/",g.max_health()," trap_left=",loop.trap_left,
		" knife_whoosh=",g.knife_whoosh_count-knife_before," shots=",shots,
		" props=",prop_count," grenades=",g.grenades," frames=",frame_no)
	var ok:bool=mp_ok and shoulder and muted and shots==3 \
		and g.special_weapon=="heavy_rifle" and g.perks.has("vital") \
		and g.max_health()==150 and loop.trap_left>0.0 \
		and g.knife_whoosh_count>knife_before and prop_count>=16 \
		and g.pause_panel.mic_button.text=="MIC" and frame_no>=120
	print("BLOQUE6 CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
