extends SceneTree
## Real gameplay: title -> district street, GLB zombies shamble, one takes a
## hit (flinch lean), one collapses. Frames for GIF proof, no fixtures.
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/glbf_%03d.png"%[dir,frame_no])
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
	g.top_down=false
	g.yaw=-1.35; g.pitch=-0.30; g.move_camera()
	var fwd:Vector3=-g.player.global_transform.basis.z
	var kinds=["walker","runner","brute"]
	var spawned:Array[Node3D]=[]
	for i in range(3):
		g.spawn_wave_actor(kinds[i],g.player.position+fwd*(5.0+float(i)*1.6)+Vector3(float(i-1)*1.8,0,0),i)
		spawned.append(g.wave_actors[g.wave_actors.size()-1])
	var models:=0
	for a in spawned:
		if bool(a.get_meta("is_glb",false)): models+=1
	for i in range(150):
		await process_frame; shot()
		if i==55:
			g.hit_wave_enemy(spawned[0],spawned[0].position+Vector3(0,1.2,0),1,fwd)
		if i==75:
			g.hit_wave_enemy(spawned[0],spawned[0].position+Vector3(0,1.2,0),1,fwd)
		if i==95:
			g.hit_wave_enemy(spawned[1],spawned[1].position+Vector3(0,1.2,0),99,fwd)
	var collapsed:=bool(spawned[1].get_meta("collapsed",false))
	print("CAPTURE models=",models," collapsed=",collapsed," frames=",frame_no)
	var ok:=models>=3 and collapsed and frame_no>=150
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
