extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	for i in range(1,5):
		if g.wave!=i or not await clear_round(): quit(1);return
		g.process_wave(g.wave_delay+.01)
	for i in 180:
		g.process_wave(1./60.)
		if not g.wave_actors.is_empty(): break
	if g.wave!=5 or g.wave_actors.is_empty(): quit(1);return
	var actor:Node3D=g.wave_actors[0]
	for i in 10: g.process_wave(1./60.)
	var dog:=actor.get_node("FirehoundVisual")
	var mask:=dog.get_node("Chest/Head/AshMask") as MeshInstance3D
	var jaw:=dog.get_node("Chest/Head/Jaw/AshMandible") as MeshInstance3D
	var fire:=dog.get_node("Chest/Embers") as Node3D
	var weighted:=0
	for m in dog.find_children("*","MeshInstance3D",true,false):
		if m.skin and m.is_visible_in_tree(): weighted+=1
	var face:bool=mask.is_visible_in_tree() and jaw.is_visible_in_tree() and mask.mesh.get_surface_count()==2 and jaw.mesh.get_surface_count()>0
	var plumes:=fire.get_child_count()
	var cores:=0
	for plume in fire.get_children():
		var core:=plume.get_node_or_null("HotCore") as MeshInstance3D
		if core and core.is_visible_in_tree() and core.material_override.emission_enabled: cores+=1
	var face_id:=mask.get_instance_id()
	var kills:int=g.enemies_downed
	g.hit_wave_enemy(actor,actor.position,999)
	g.hit_wave_enemy(actor,actor.position,999)
	var once:bool=g.enemies_downed==kills+1 and not fire.is_visible_in_tree()
	var burst:Node=g.get_node_or_null("FirehoundAshPop")
	var burst_id:int=burst.get_instance_id() if burst else 0
	# Ash burst lifetime .36s; the actual corpse remains for its game-defined
	# .47s fall + 6s retention. Distinguish those two cleanup points.
	for i in 60: await process_frame
	var ash_gone:bool=burst_id!=0 and not is_instance_id_valid(burst_id)
	for i in 420: await process_frame
	var cleanup:bool=ash_gone and not is_instance_id_valid(face_id)
	var ok:bool=weighted==1 and face and plumes>0 and cores==plumes and once and cleanup
	print("REDESIGN weighted=",weighted," face=",face," plumes=",plumes," cores=",cores," once=",once," cleanup=",cleanup)
	quit(0 if ok else 1)
