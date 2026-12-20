extends SceneTree
## Bloque7 Arte hellhound real gameplay capture: title PLAY -> district1,
## spawn 3 dogs (kind "dog") que corren al jugador, muerden, uno muere
## (Death clip). Xvfb:
## godot --path . --script res://tests/arte_b7_hellhound_capture.gd -- <outdir>
var dir:="/tmp"
var frame_no:=0
var tick_no:=0
var game:Node=null
func shot()->void:
	tick_no+=1
	if tick_no%2!=0:
		return
	root.get_texture().get_image().save_png("%s/b7_%03d.png"%[dir,frame_no])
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
	title.play.pressed.emit()
	var g:Node=null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("ARTE B7 CAPTURE FAIL launch"); quit(1); return
	for i in range(900):
		if not g.intro_playing: break
		await process_frame
	game=g
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	# Player en la calle, mirando a los perros que vienen de frente.
	g.player.position=Vector3(0,0,13.2)
	g.yaw=0.0; g.pitch=-0.10; g.move_camera()
	await frames(12)
	var dogs:Array=[]
	for i in 3:
		g.spawn_wave_actor("dog",Vector3(-1.6+1.6*i,0,5.2+0.7*i),i)
		dogs.append(g.wave_actors[g.wave_actors.size()-1])
	var ap:AnimationPlayer=dogs[0].find_child("AnimationPlayer",true,false)
	var skel:Skeleton3D=dogs[0].find_child("Skeleton3D",true,false)
	var bones:int=skel.get_bone_count() if skel else 0
	var clips:Array=ap.get_animation_list() if ap else []
	var start_z:float=dogs[1].position.z
	await frames(140) # corren ~8 m hasta el jugador y muerden
	var ran:float=dogs[1].position.z-start_z
	var hp_before:int=g.health
	# Matar uno: Death clip, sin flip de actor.
	g.hit_wave_enemy(dogs[0],dogs[0].position+Vector3.UP*0.6,99)
	var dead_clip:String=ap.current_animation if ap else ""
	await frames(36)
	print("ARTE B7 dogs=",dogs.size()," bones=",bones," clips=",clips.size(),
		" clip_list=",clips," ran_m=",snappedf(ran,0.01),
		" hp_before_kill=",hp_before," dead_clip=",dead_clip,
		" dog_rot_x=",snappedf(dogs[0].rotation.x,0.01) if is_instance_valid(dogs[0]) else -9,
		" frames=",frame_no)
	var ok:bool=bones>=40 and clips.size()>=12 and ran>3.0 \
		and dead_clip=="Death" and (not is_instance_valid(dogs[0]) or absf(dogs[0].rotation.x)<0.05) \
		and frame_no>=90
	print("ARTE B7 CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
