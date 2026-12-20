extends SceneTree
## Real gameplay: title -> district street, Polyy CC0 silhouette variety
## (walker/runner/brute pools) shambles at the player. Bloque3 Arte.
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/cc0z_%03d.png"%[dir,frame_no])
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
	Engine.time_scale=0.35
	g.player.position=Vector3(-7.0,0,19.5)
	g.yaw=-1.35; g.pitch=-0.30; g.move_camera()
	var fwd:Vector3=-g.player.global_transform.basis.z
	var side:Vector3=g.player.global_transform.basis.x
	var kinds=["walker","walker","walker","walker","runner","runner","brute","brute"]
	var before:int=g.wave_actors.size()
	for i in range(kinds.size()):
		var row:=float(i/4)
		var col:=float(i%4)-1.5
		g.spawn_wave_actor(kinds[i],g.player.position+fwd*(5.2+row*2.2)+side*col*1.9,i)
	var models:=[]
	for a in g.wave_actors.slice(before):
		var m:=str(a.get_meta("glb_model",""))
		if m!="" and not models.has(m): models.append(m)
	for i in range(110):
		await process_frame; shot()
	print("CAPTURE models=",models," frames=",frame_no)
	var ok:=models.size()>=6 and frame_no>=110
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
