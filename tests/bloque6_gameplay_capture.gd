extends SceneTree
## Bloque6 real gameplay capture: title PLAY -> district street shoulder,
## ROUND 5 hounds in fog + car alarm, then ROUND 11 boss + adds, real fire.
## No fixtures: start_special_round is the director entry used by gameplay.
## godot --path . --script res://tests/bloque6_gameplay_capture.gd -- <outdir>
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/b6_%03d.png"%[dir,frame_no])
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
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("BLOQUE6 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	g.health=100
	Engine.time_scale=0.45
	g.set_camera_mode(false) # shoulder third-person
	g.player.position=Vector3(0.0,0,12.4)
	g.yaw=PI; g.pitch=-0.10; g.move_camera()
	# ROUND 5: hounds + fog + alarm.
	var info:Dictionary=g.start_special_round(5)
	var alarm_seen:bool=g.alarm_car>=0
	var fog_peak:=0.0
	var shots:=0
	for i in range(78):
		var t:=float(i)/78.0
		g.player.position=Vector3(lerpf(0.0,-1.2,t),0,lerpf(12.4,13.0,t))
		g.yaw=PI+sin(t*5.0)*0.16
		g.move_camera()
		g.health=100
		fog_peak=maxf(fog_peak,g.fog_level)
		if i==46 or i==60:
			g.fire_cd=0.0; g.fire(); shots+=1
		await process_frame; shot()
	var dogs_seen:=0
	for a in g.wave_actors:
		if is_instance_valid(a) and a.get_meta("kind","")=="dog": dogs_seen+=1
	# ROUND 11: boss + adds, red fog tint, hp bar.
	g.player.position=Vector3(0.0,0,12.2)
	g.yaw=PI; g.pitch=-0.06; g.move_camera()
	var binfo:Dictionary=g.start_special_round(11)
	var boss_seen:=false
	for i in range(78):
		var t:=float(i)/78.0
		g.player.position=Vector3(lerpf(0.0,1.0,t),0,lerpf(12.2,11.7,t))
		g.yaw=PI+sin(t*4.0)*0.12
		g.move_camera()
		g.health=100
		for a in g.wave_actors:
			if is_instance_valid(a) and a.get_meta("kind","")=="boss": boss_seen=true
		if i==30 or i==48 or i==66:
			g.fire_cd=0.0; g.fire(); shots+=1
		await process_frame; shot()
	Engine.time_scale=1.0
	print("BLOQUE6 CAPTURE dogs_info=",info," boss_info=",binfo," dogs_seen=",dogs_seen," boss_seen=",boss_seen," alarm=",alarm_seen," fog_peak=",fog_peak," shots=",shots," frames=",frame_no)
	var ok:bool=info.get("phase","")=="dogs" and binfo.get("phase","")=="boss" and dogs_seen>=3 and boss_seen and alarm_seen and fog_peak>0.55 and shots==5 and frame_no>=150
	print("BLOQUE6 CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
