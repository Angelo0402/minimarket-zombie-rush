extends SceneTree

func _initialize()->void:
	call_deferred("run")

func wait_for(level: int)->Node:
	for i in range(400):
		if is_instance_valid(current_scene) and current_scene.get("district")==level:
			return current_scene
		await process_frame
	return null

func run()->void:
	var title:Node=(load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene=title
	title.play.pressed.emit()
	var g:Node=await wait_for(1)
	if not is_instance_valid(g):
		print("FAIL launch")
		quit(1)
		return
	var intro:bool=g.intro_playing and not g.ui.visible
	await create_timer(3.57).timeout
	intro=intro and not g.intro_playing and g.ui.visible and g.wave_actors.size()==2
	g.set_process(false)
	var a:Node3D=g.wave_actors[0]
	a.position=Vector3(0,0,14.5)
	g.fx.flame(0.03,Vector3(0,1.0,16.6),Vector3.FORWARD)
	var lit:bool=g.fx.active and g.fx.burned.has(a) and a.get_meta("hp")==2
	g.fx.end_flame()
	await create_timer(0.99).timeout
	var died:bool=not g.wave_actors.has(a) and g.fx.burned.has(a)
	await create_timer(0.65).timeout
	died=died and g.drops.size()==1
	var b:Node3D=g.wave_actors[0]
	b.position=Vector3(0,0,13.6)
	g.yaw=0.0
	g.player.position=Vector3(0,0,19.3)
	g.throw_grenade()
	await create_timer(0.62).timeout
	var grenade:bool=g.grenades==1 and g.fx.blasts==1 and g.wave_actors.is_empty()
	g.money=99
	g.restart_run()
	await process_frame
	await process_frame
	g=await wait_for(1)
	if not is_instance_valid(g):
		quit(1)
		return
	var restart:bool=g.money==0 and g.grenades==2 and not g.intro_playing
	g.money=21
	g.load_next_district()
	g=await wait_for(2)
	if not is_instance_valid(g):
		quit(1)
		return
	for i in range(5):
		await process_frame
	g.set_process(false)
	g.player.position=g.chest.position+Vector3(0,0,0.6)
	var rare:String=g.chest.rarity
	g.chest.interact()
	var rolled:bool=g.chest.opened and is_instance_valid(g.chest.loot) and g.chest.loot.get_child_count()>=2
	g.chest.interact()
	rolled=rolled and g.chest.claimed and g.active_weapon_rarity()==rare
	g.money=123
	g.restart_run()
	await process_frame
	await process_frame
	g=await wait_for(2)
	if not is_instance_valid(g):
		quit(1)
		return
	for i in range(5):
		await process_frame
	var recovered:bool=g.money==21 and g.chest.claimed and g.chest.rarity==rare and g.active_weapon_rarity()==rare
	print("MILESTONE intro=",intro," flame=",lit," burn=",died," grenade=",grenade," reset=",restart," chest=",rolled," save=",recovered)
	quit(0 if intro and lit and died and grenade and restart and rolled and recovered else 1)
