extends "res://tests/open_world_crawler_smoke.gd"
const BodyQA:=preload("res://tests/open_world_zombie_roster_expanded_smoke.gd")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var ok:bool=g.endless_open_world
	for slot in 2:
		for actor in g.wave_actors:actor.queue_free()
		g.wave_actors.clear()
		g.wave_queue.clear()
		g.wave=5
		g.wave_delay=.01
		g.process_wave(.1)
		ok=ok and g.wave==6
		for actor in g.wave_actors:actor.queue_free()
		g.wave_actors.clear()
		g.d1_boarded_entry.release_route()
		g.wave_queue.assign(["walker"])
		g.horde_spawned=slot
		g.horde_delay=0.
		g.horde_seen_waits=0
		g.player.position=Vector3(0,0,90)
		g.camera.look_at_from_position(Vector3(0,2.5,89),Vector3(0,1,102),Vector3.UP)
		g.update_horde(1.)
		if g.wave_actors.size()!=1:print("FAIL spawn");quit(1);return
		var c:Node3D=g.wave_actors[0]
		var model:String=c.get_meta("walker_model_path","")
		ok=ok and model.ends_with("repartidora_freezer.glb" if slot==0 else "/cajero_nocturno.glb")
		var rig:Skeleton3D=c.get_meta("walker_rig")
		var body:MeshInstance3D=c.get_meta("walker_mesh")
		var full:=body.mesh
		var outfit:=rig.get_node_or_null("DistrictWardrobe")
		var kills:int=g.enemies_downed
		var cash:int=g.money
		var drops:int=g.drops.size()
		ok=await grenade_at(c) and ok
		if not c.has_meta("crawler") or c.get_meta("walker_rig",null)!=rig:print("FAIL weighted conversion slot=",slot);quit(1);return
		ok=ok and c.get_meta("hp")==2 and c.get_meta("walker_mesh")==body and body.mesh!=full and outfit==rig.get_node_or_null("DistrictWardrobe") and BodyQA.body_ok(c,rig,body)
		var removed:=0
		var face:bool=c.get_meta("muse_zombie",false)
		for s in full.get_surface_count():
			var a:=full.surface_get_arrays(s)
			var b:=body.mesh.surface_get_arrays(s)
			removed+=a[Mesh.ARRAY_INDEX].size()-b[Mesh.ARRAY_INDEX].size()
			if full.surface_get_material(s).resource_name=="Face":face=b[Mesh.ARRAY_COLOR]==a[Mesh.ARRAY_COLOR] and b[Mesh.ARRAY_INDEX]==a[Mesh.ARRAY_INDEX]
		ok=ok and face and removed>0 and g.enemies_downed==kills and g.money==cash and g.drops.size()==drops
		var p:=c.position
		ok=ok and g.nearest_contact(p+Vector3(-1,.35,0),p+Vector3(1,.35,0)).get("actor")==c and g.nearest_contact(p+Vector3(-1,1.45,0),p+Vector3(1,1.45,0)).get("actor")!=c
		var start_l:=rig.get_bone_pose_rotation(rig.find_bone(c.get_meta("walker_bone_aliases",{}).get("UpperArm.L","UpperArm.L")))
		var start_r:=rig.get_bone_pose_rotation(rig.find_bone(c.get_meta("walker_bone_aliases",{}).get("UpperArm.R","UpperArm.R")))
		var swing_l:=0.
		var swing_r:=0.
		for i in 90:
			g.process_wave(1./60.)
			swing_l=maxf(swing_l,start_l.angle_to(rig.get_bone_pose_rotation(rig.find_bone(c.get_meta("walker_bone_aliases",{}).get("UpperArm.L","UpperArm.L")))))
			swing_r=maxf(swing_r,start_r.angle_to(rig.get_bone_pose_rotation(rig.find_bone(c.get_meta("walker_bone_aliases",{}).get("UpperArm.R","UpperArm.R")))))
		ok=ok and swing_l>.1 and swing_r>.1 and c.position.distance_to(p)>.05 and g.wave==6 and g.wave_delay<0
		var mount:Node3D=c.get_meta("walker_visual")
		var death_start:=mount.global_transform
		g.hit_wave_enemy(c,c.position,2)
		var payout:int=g.drops.size()
		g.hit_wave_enemy(c,c.position,2)
		for i in 60:await process_frame
		var corpse:=mount.global_transform
		var stays_prone:bool=corpse.basis.is_equal_approx(death_start.basis) and corpse.origin.distance_to(death_start.origin+Vector3.DOWN*.018)<.002
		ok=ok and stays_prone and g.enemies_downed==kills+1 and g.drops.size()==payout+1 and int(g.drops.back().get_meta("value"))==10 and g.wave_actors.is_empty()
		g.process_wave(.02)
		g.process_wave(g.wave_delay+.01)
		ok=ok and g.wave==7
		print("WEIGHTED slot=",slot," removed_indices=",removed," face=",face," arm swings=",swing_l,"/",swing_r," prone corpse=",stays_prone," cumulative=",ok)
	quit(0 if ok else 1)
