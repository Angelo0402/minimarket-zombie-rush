extends SceneTree
## Capture the default from a fresh isolated profile; no explicit select override.
const Chars := preload("res://characters/angelo/angelo_characters.gd")
var dir := ""
var frames := 0
func _initialize(): run.call_deferred()
func capture(name: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name))
func run():
	dir = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1170,540)
	root.content_scale_size = root.size
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if FileAccess.file_exists("user://wardrobe.cfg"): quit(3); return
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.multiplayer_button.pressed.emit()
	await scene_changed
	for i in 20: await process_frame
	var lobby=current_scene
	if lobby.my_character != Chars.DEFAULT_ID: quit(2); return
	await capture("lobby.png")
	lobby._back_to_title()
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing and is_instance_valid(g.player): break
		await process_frame
	if g.player.get_meta("angelo_character_id")!=Chars.DEFAULT_ID or not is_instance_valid(g.operator_grip): quit(4); return
	var before:Vector3=g.player.position
	var ammo:int=g.pistol_ammo
	for i in 140:
		g.stick=Vector2(0,-0.7) if i>=8 and i<70 else Vector2.ZERO
		if i==75: g.fire_cd=0.;g.fire()
		if i==104: g.fire_cd=0.;g.fire()
		await process_frame
		if i%2==0:
			await capture("frame_%03d.png"%frames)
			frames+=1
	g.stick=Vector2.ZERO
	var moved:float=g.player.position.distance_to(before)
	print("OPERATOR_DEFAULT_CAPTURE id=",g.player.get_meta("angelo_character_id")," wave=",g.wave," moved=",moved," ammo=",ammo," -> ",g.pistol_ammo," frames=",frames)
	quit(0 if frames==70 and moved>0.5 and g.pistol_ammo<ammo else 5)
