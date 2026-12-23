extends SceneTree
func _initialize(): run.call_deferred()
func run():
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing: await process_frame
	var w=g.wall_weapon
	var box=AABB()
	var n=0
	for m in w.mount.find_children("*","MeshInstance3D",true,false):
		var b:AABB=m.global_transform*m.get_aabb()
		box=b if n==0 else box.merge(b)
		n+=1
	g.money=60
	g.player.position=w.position-Vector3(0,0,.65)
	w.interact()
	var blocked_back:bool=not w.in_range() and g.money==60 and not w.owned()
	g.player.position=w.position+Vector3(0,0,1.4)
	w.interact()
	w.interact()
	var ok:bool=blocked_back and w.position.z>11.95 and n>0 and box.size.x>=.47 and box.size.x<=.53 and g.money==30 and g.special_weapon=="smg" and int(g.special_ammo["smg"])==20
	print("LOCAL GOODS SMG; size=",box.size," price_after_two_presses=",60-g.money," ammo=",g.special_ammo["smg"]," pass=",ok)
	quit(0 if ok else 1)
