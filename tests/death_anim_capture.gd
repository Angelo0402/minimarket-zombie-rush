extends SceneTree
## Real gameplay capture PRUEBA: Title -> Play -> district 1, player dies,
## death_front plays before restart. Frames to argv[0].
var dir := "/tmp"
var frame_no := 0
func shot() -> void:
	root.get_texture().get_image().save_png("%s/death_%02d.png" % [dir, frame_no])
	frame_no += 1
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title.play.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("DEATH_CAPTURE FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.yaw = 0.0
	g.pitch = -0.10
	g.move_camera()
	for i in 8:
		await process_frame
		shot()
	g.hurt_player(999, g.player.position + Vector3(0, 0, -2))
	var anim_name := ""
	if g.player.has_meta("angelo_character"):
		var chars = preload("res://characters/angelo/angelo_characters.gd")
		var anim = chars._find_anim(g.player.get_meta("angelo_character"))
		if anim != null:
			anim_name = anim.current_animation
	print("DEATH_CAPTURE health=", g.health, " death_left=", g.death_left, " anim=", anim_name)
	for i in 90:
		await process_frame
		if i % 3 == 0: shot()
		if not is_instance_valid(g) or g.resetting_run:
			break
	print("DEATH_CAPTURE frames=", frame_no)
	var ok: bool = anim_name == "death_front" and frame_no > 10
	print("DEATH_CAPTURE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
