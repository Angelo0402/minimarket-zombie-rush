extends SceneTree
## Real gameplay: title -> district1, zombie in front, knife swing hits,
## then zombie hits player flinch. No letters on objects.
var dir:="/tmp"
var frame_no:=0
func shot()->void:
	root.get_texture().get_image().save_png("%s/real_%02d.png"%[dir,frame_no])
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
	g.player.position=Vector3(0,0,14.5)
	g.yaw=0.0; g.pitch=-0.12; g.move_camera()
	for i in 10:
		await process_frame; shot()
	# place a real wave zombie in knife arc
	var z:Node3D=null
	for i in range(600):
		if not g.wave_actors.is_empty():
			z=g.wave_actors[0]; break
		await process_frame
	if not is_instance_valid(z):
		print("CAPTURE FAIL no zombie"); quit(1); return
	z.position=g.player.position+Vector3(0,0,-1.3)
	var hp0:int=int(z.get_meta("hp"))
	g.knife_swing()
	for i in 24:
		await process_frame; shot()
	var hp1:int=int(z.get_meta("hp")) if is_instance_valid(z) else 0
	# flinch back
	g.health=100
	var php:int=g.health
	var kc:int=g.knife_count
	var kh:int=g.knife_hits
	g.hurt_player(12,g.player.position+Vector3(0,0,-1.2))
	var fc:int=g.flinch_count
	var health_after:int=g.health
	for i in 24:
		await process_frame; shot()
	print("CAPTURE knife=",kc," hits=",kh," zhp=",hp0,"->",hp1," hp=",php,"->",health_after," flinch=",fc," frames=",frame_no)
	var ok:bool=kc>=1 and kh>=1 and hp1<hp0 and fc>=1
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
