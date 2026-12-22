extends SceneTree
## Spawn through the real Title→Play director. Total weighted bodies must stay
## exactly one. Cosmetic geometry may only ride named, valid rig attachments.
static func body_ok(a:Node3D,rig:Skeleton3D,mesh:MeshInstance3D)->bool:
	if not mesh.skin or mesh.get_node_or_null(mesh.skeleton)!=rig or not mesh.is_visible_in_tree():
		return false
	var extras:=0
	for item in a.find_children("*","MeshInstance3D",true,false):
		var part:=item as MeshInstance3D
		if part==mesh or not part.is_visible_in_tree(): continue
		var parent:=part.get_parent() as BoneAttachment3D
		if part.skin or not parent or parent.get_parent()!=rig or rig.find_bone(parent.bone_name)<0:
			return false
		if parent.name!=&"DistrictWardrobe" or not parent.bone_name in [&"Torso",&"chest"] or not part.name in [&"MarketApron",&"UtilityVest",&"CourierWrap"]: return false
		extras+=1
	return extras<=1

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
				var painted:bool=a.get_meta("muse_zombie",false) # zombie10 textured face, no legacy Face surface
				for j in mesh.mesh.get_surface_count():
					var m:=mesh.mesh.surface_get_material(j)
					if m and m.resource_name=="Face":
						var arr:=mesh.mesh.surface_get_arrays(j)
						painted=arr[Mesh.ARRAY_COLOR]!=null and arr[Mesh.ARRAY_COLOR].size()==arr[Mesh.ARRAY_VERTEX].size() and arr[Mesh.ARRAY_WEIGHTS].size()>0
				var passes:bool=body_ok(a,rig,mesh) and painted and rig.get_bone_count()==23 and model.ends_with("repartidora_freezer.glb" if slot==0 else "/cajero_nocturno.glb") and a.get_meta("kind")==kind
				print("ROSTER ",at," ",kind," ",slot," ok=",passes," face=",painted)
				ok=ok and passes
				checked+=1
	print("EXPANDED_ROSTER checked=",checked," models=",models.keys()," ok=",ok)
	quit(0 if ok and checked==12 and models.size()==2 else 1)
