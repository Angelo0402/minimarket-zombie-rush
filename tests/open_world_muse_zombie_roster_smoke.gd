extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	var ok:bool=g.endless_open_world
	var models:Dictionary={}
	var checked:=0
	for at in [Vector3(0,0,16),Vector3(0,0,90),Vector3(26,0,135)]:
		for kind in ["walker","runner"]:
			for slot in 2:
				for old in g.wave_actors: old.queue_free()
				g.wave_actors.clear()
				g.d1_boarded_entry.release_route()
				g.d1_boarded_entry.routed_wave=-1
				g.ground_routed_wave=-1
				g.wave_queue.assign([kind])
				g.horde_spawned=slot
				g.horde_delay=0.0
				g.horde_seen_waits=0
				g.player.position=at
				g.camera.look_at_from_position(at+Vector3.UP*3,at+Vector3(0,1,9),Vector3.UP)
				for i in 5:
					g.update_horde(1.0)
					if not g.wave_actors.is_empty(): break
				if g.wave_actors.size()!=1:
					print("FAIL native spawn ",at,kind,slot)
					ok=false
					continue
				var a:Node3D=g.wave_actors[0]
				if not a.has_meta("walker_rig"):
					print("FAIL missing rig ",at,kind,slot)
					ok=false
					continue
				var mesh:MeshInstance3D=a.get_meta("walker_mesh")
				var rig:Skeleton3D=a.get_meta("walker_rig")
				var model:String=a.get_meta("walker_model_path")
				models[model]=true
				var visible:=0
				for part in a.find_children("*","MeshInstance3D",true,false):
					if part.is_visible_in_tree():visible+=1
				var weighted:bool=visible==1 and mesh.is_visible_in_tree() and mesh.skin!=null and mesh.get_node_or_null(mesh.skeleton)==rig and not a.get_node("CharacterSkeleton").is_visible_in_tree()
				var p:AnimationPlayer=a.get_meta("walker_player")
				var expected:="Run" if kind=="runner" else "Walk"
				var authored:=p.has_animation("Idle") and p.has_animation(expected)
				var saw:=false
				for i in 600:
					g.process_wave(1./60.)
					if p.assigned_animation==StringName(expected):
						saw=true
						break
				var passes:bool=weighted and authored and saw and a.get_meta("muse_zombie",false) and rig.get_bone_count()==23 and model.ends_with("repartidora_freezer.glb" if slot==0 else "/cajero_nocturno.glb") and a.get_meta("kind")==kind and g.wave_actors.count(a)==1
				print("MUSE_ROSTER ",at," ",kind," ",slot," ok=",passes," visible=",visible," clip=",p.assigned_animation)
				ok=ok and passes
				checked+=1
	print("MUSE_ROSTER_ALL checked=",checked," models=",models.keys()," ok=",ok)
	quit(0 if ok and checked==12 and models.size()==2 else 1)
