extends SceneTree
## Real gameplay capture PRUEBA bloque5: title -> district1, mystery
## crate roll+take, vital perk buy, electric trap kills zombie in door.
## Money set only to show buys in capture (earn loop is kill $10).
var dir:="/tmp"
var frame_no:=0
var tick_no:=0
func shot()->void:
	tick_no+=1
	if tick_no%3!=0:
		return
	root.get_texture().get_image().save_png("%s/real_%02d.png"%[dir,frame_no])
	frame_no+=1
func _initialize()->void:
	root.size=Vector2i(1170,540)
	var out:=OS.get_cmdline_user_args()
	if out.size()>0: dir=out[0]
	call_deferred("run")
func frames(g:Node,n:int)->void:
	for i in n:
		await process_frame
		shot()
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
	g.set_camera_mode(false) # shoulder, Angelo direction
	var loop:Node=g.market_loop
	g.money=200
	g.refresh()
	# 1) mystery crate: approach, roll (beam+roulette), take
	g.player.position=loop.crate.position+Vector3(0.7,0,2.0)
	g.yaw=0.38; g.pitch=-0.10; g.move_camera()
	await frames(g,18)
	loop.forced_roll="heavy_rifle"
	loop.interact_nearest()
	await frames(g,90)
	loop.interact_nearest() # take
	await frames(g,24)
	# 2) vital perk machine
	g.player.position=loop.machines["vital"].position+Vector3(0.5,0,2.2)
	g.yaw=0.0; g.pitch=-0.08; g.move_camera()
	await frames(g,18)
	g.health=70
	loop.interact_nearest()
	await frames(g,24)
	# 3) electric trap at the door with a real wave zombie in it
	g.player.position=loop.trap_switch.position+Vector3(0,0,1.2)
	g.yaw=0.35; g.pitch=-0.08; g.move_camera()
	loop.interact_nearest()
	g.player.position=Vector3(0,0,13.2)
	g.yaw=0.0; g.pitch=-0.10; g.move_camera()
	if not g.wave_actors.is_empty():
		g.wave_actors[0].position=Vector3(0,0,9.03)
	await frames(g,90)
	print("CAPTURE money=",g.money," weapon=",g.special_weapon," vital=",g.perks.has("vital")," hp=",g.health,"/",g.max_health()," trap_left=",loop.trap_left," zombies=",g.wave_actors.size()," frames=",frame_no)
	var ok:bool=g.special_weapon=="heavy_rifle" and g.perks.has("vital") and g.max_health()==150 and loop.trap_left>0.0
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
