extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1200:
		if not g.intro_playing: break
		await process_frame
	if g.intro_playing or not g.is_open_world_run() or not await clear_round():
		quit(1)
		return
	g.wave=4
	g.process_wave(g.wave_delay+.01)
	for i in 600:
		if not g.wave_actors.is_empty(): break
		g.process_wave(1./60.)
	if g.wave_actors.is_empty() or not g.wave_actors[0].has_meta("firehound"):
		quit(1)
		return
	var a:Node3D=g.wave_actors[0]
	g.set_process(false)
	a.position=g.player.position+Vector3(.8,0,0)
	g.health=100
	var down:int=g.enemies_downed
	g.hit_wave_enemy(a,a.position,999)
	g.hit_wave_enemy(a,a.position,999)
	var burst:=g.get_node_or_null("FirehoundAshPop") as Node3D
	var visual:=a.get_node_or_null("FirehoundVisual") as Node3D
	var once:bool=not g.wave_actors.has(a) and g.enemies_downed==down+1 and g.health==98
	var structure:bool=is_instance_valid(burst) and burst.get_child_count()==10 and burst.has_node("FlashCore") and is_instance_valid(visual)
	if not structure:
		print("DOG DEATH missing production visual: ",structure)
		quit(1)
		return
	for i in 6: await process_frame
	var core:=burst.get_node("FlashCore") as MeshInstance3D
	var visible_core:bool=core.is_visible_in_tree() and core.scale.x>1.0
	for i in 12: await process_frame
	var reach:float=(burst.get_child(1) as Node3D).position.length()
	var collapse:bool=visual.rotation.z>1.20 and absf(a.rotation.x)<.25 and not visual.get_node("Chest/Embers").visible
	for i in 23: await process_frame
	var clean_burst:=not is_instance_valid(burst)
	for i in 420: await process_frame
	var clean_corpse:=not is_instance_valid(a)
	var ok:=once and visible_core and reach>.8 and collapse and clean_burst and clean_corpse
	print("DOG DEATH live: once=",once," core=",visible_core," radius=",reach," sideways=",collapse," burst_freed=",clean_burst," corpse_freed=",clean_corpse," pass=",ok)
	quit(0 if ok else 1)
