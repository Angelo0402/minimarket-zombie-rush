extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func touch(p:Vector2, down:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=3
	e.position=p
	e.pressed=down
	root.push_input(e,true)
func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	if g.intro_playing or not g.is_open_world_run():
		quit(2)
		return
	g.weapon_collected=true
	g.rifle_ammo=g.rifle_capacity()
	g.equip(true)
	var p:Vector2=g.fire_button_center()
	var before:int=g.ammo
	touch(p,true)
	var owner:int=g.shoot_touch
	for i in 42: await process_frame
	var held:int=g.ammo
	touch(p,false)
	for i in 30: await process_frame
	var stopped:bool=g.ammo==held and g.shoot_touch==-1
	print("TITLE PLAY RIFLE before=",before," held=",held," end=",g.ammo," finger=",owner," stopped=",stopped)
	quit(0 if before-held>=3 and stopped and owner==3 else 1)
