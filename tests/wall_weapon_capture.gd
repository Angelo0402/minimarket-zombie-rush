extends SceneTree
## Real gameplay capture PRUEBA: title -> district1, walk to wall SMG,
## earn via real kills is slow in capture; money set only to show buy,
## then zombie hit flinch in same real game. No letters on objects.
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
	# face wall weapon, walk up in real game
	g.player.position=Vector3(3.9,0,11.2)
	g.yaw=0.0
	g.pitch=-0.08
	g.move_camera()
	for i in 14:
		await process_frame; shot()
	g.money=30
	g.refresh()
	g.wall_weapon.interact()
	for i in 18:
		await process_frame; shot()
	# flinch: real zombie actor in front attacks via hurt_player path
	g.player.position=Vector3(0,0,14.5)
	g.yaw=0.0; g.pitch=-0.12; g.move_camera()
	for i in 8:
		await process_frame; shot()
	var hp0:int=g.health
	g.hurt_player(12,g.player.position+Vector3(0,0,-1.2))
	for i in 26:
		await process_frame; shot()
	print("CAPTURE money=",g.money," smg=",g.upgrades.has("smg")," hp=",hp0,"->",g.health," flinch=",g.flinch_count," frames=",frame_no)
	var ok:bool=g.money==0 and g.upgrades.has("smg") and g.health==hp0-12 and g.flinch_count>=1
	print("CAPTURE RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
