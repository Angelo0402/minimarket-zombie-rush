extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	for yard in [false,true]:
		if not await run_case(yard):
			quit(1)
			return
	quit(0)

func run_case(yard:bool)->bool:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	var player=g.player
	var hud=g.night_hud
	if not await clear_round():
		return false
	g.wave=9
	g.process_wave(g.wave_delay+.01)
	if g.wave!=10 or not await clear_round():
		return false
	if yard:
		player.position=Vector3(29,0,135)
		g.camera.look_at_from_position(Vector3(29,2.5,135),Vector3(40,1,135),Vector3.UP)
	var at:Vector3=player.position
	g.process_wave(g.wave_delay+.01)
	var intact:bool=g.wave==11 and current_scene==g and g.player==player and g.player.position==at and g.district==1 and not g.changing_map
	var reserved:Array=g.wave_queue.duplicate()
	g.start_wave()
	var repeat_ok:bool=g.wave_queue==reserved and g.wave==11 and reserved.count("street_custodian")==1
	# This inherited Foreman-only regression isolates its own encounter after
	# checking the second boss reservation. The full dual-boss test validates
	# the unmodified production queue and both deaths.
	g.wave_queue.erase("street_custodian")
	var ids:Dictionary={}
	var durable:=false
	var one_kill:=false
	var held:=false
	var contact_ok:=false
	var art_ok:=false
	for f in 12000:
		for a in g.wave_actors.duplicate():
			if a.has_meta("street_boss"):
				if not ids.has(a.get_instance_id()):
					# Clear any naturally started cast before staging isolated pursuit/melee.
					g.BossFire.clear(a)
					a.set_meta(&"boss_fire_cooldown",9999.)
					ids[a.get_instance_id()]=true
					var ok:bool=a.get_meta("hp")==28 and a.scale.y>=1.7
					art_ok=a.get_node_or_null("CharacterSkeleton/Visual_Head")!=null and not a.has_meta("roof_boss")
					var rig:=a.get_meta("boss_rig",null) as Skeleton3D
					var mesh:=a.get_meta("boss_mesh",null) as MeshInstance3D
					if rig==null or mesh==null or mesh.skin==null or not mesh.is_visible_in_tree() or rig.get_bone_count()!=66:
						print("Boss missing visible 66-bone skinned body")
						return false
					var visual:=a.get_meta("boss_visual") as Node3D
					for m in a.find_children("*","MeshInstance3D",true,false):
						if m.is_visible_in_tree() and not visual.is_ancestor_of(m) and visual!=m: art_ok=false
					var ap:=a.get_meta("boss_player") as AnimationPlayer
					var clipmap:Dictionary=a.get_meta("boss_clips")
					for semantic in ["Walk","Punch","RecieveHit","Defeat"]:
						if not clipmap.has(semantic) or not ap.has_animation(clipmap[semantic]): return false
					var visual_box:AABB=_world_skin_box(mesh,rig)
					print("boss imported mesh bounds=",visual_box," bones=",rig.get_bone_count())
					if visual_box.size.y<3.2 or visual_box.size.y>3.9 or maxf(visual_box.size.x,visual_box.size.z)>3.1: return false
					var old_pos:Vector3=a.position
					var walk_pose:Array=[]
					for j in rig.get_bone_count(): walk_pose.append(rig.get_bone_pose_rotation(j))
					for tick in 15: g.process_wave(1./60.)
					var walk_joints:=0
					for j in rig.get_bone_count():
						if rig.get_bone_pose_rotation(j).angle_to(walk_pose[j])>.015: walk_joints+=1
					art_ok=art_ok and walk_joints>=2 and a.position.distance_to(old_pos)>.01
					print("yard=",yard," walk joints=",walk_joints," walk bounds=",_world_skin_box(mesh,rig))
					var old_player:Vector3=g.player.position
					var old_health:int=g.health
					var delay:float=g.horde_delay
					g.player.position=Vector3(0,0,16.1)
					a.position=Vector3(0,0,17.3)
					g.health=100
					g.horde_delay=99.
					a.set_meta("swing",0.)
					a.set_meta("attack",-1.)
					a.set_meta("recoil",0.)
					var pose_before:Array=[]
					for j in rig.get_bone_count(): pose_before.append(rig.get_bone_pose_rotation(j))
					g.process_wave(.01)
					g.process_wave(.70)
					var moving_joints:=0
					for j in rig.get_bone_count():
						if rig.get_bone_pose_rotation(j).angle_to(pose_before[j])>.015: moving_joints+=1
					print("attack moving joints=",moving_joints," attack bounds=",_world_skin_box(mesh,rig))
					art_ok=art_ok and moving_joints>=2
					var before:bool=g.health==100
					g.process_wave(.06)
					var strike:bool=g.health==77
					g.process_wave(.10)
					contact_ok=before and strike and g.health==77
					a.position=old_pos
					g.player.position=old_player
					g.health=old_health
					g.horde_delay=delay
					for i in 3: g.hit_wave_enemy(a,a.position+Vector3.UP,1)
					durable=ok and g.wave_actors.has(a) and a.get_meta("hp")==25
				if g.wave_queue.is_empty() and g.wave_actors.size()==1:
					held=g.wave_delay<=0 and g.wave==11
					var prior:int=g.enemies_downed
					g.hit_wave_enemy(a,a.position+Vector3.UP,99)
					g.hit_wave_enemy(a,a.position+Vector3.UP,99)
					one_kill=g.enemies_downed==prior+1
			else:
				g.hit_wave_enemy(a,a.position+Vector3.UP,99)
		if g.wave_delay>0: break
		g.health=100
		g.process_wave(1./60.)
		if f%45==0: await process_frame
	if g.wave_delay>0: g.process_wave(g.wave_delay+.01)
	var next:bool=g.wave==12 and current_scene==g and g.night_hud==hud and (not g.wave_actors.is_empty() or not g.wave_queue.is_empty())
	print("STREET BOSS repeat=",repeat_ok," rig=",art_ok," contact=",contact_ok," intact=",intact," distinct=",ids.size()," durable=",durable," held=",held," single_kill=",one_kill," next=",next)
	return repeat_ok and art_ok and contact_ok and intact and ids.size()==1 and durable and held and one_kill and next

func _world_skin_box(mesh:MeshInstance3D,rig:Skeleton3D)->AABB:
	rig.force_update_all_bone_transforms()
	var matrices:Array[Transform3D]=[]
	for idx in mesh.skin.get_bind_count():
		var joint:=mesh.skin.get_bind_bone(idx)
		if joint<0: joint=rig.find_bone(mesh.skin.get_bind_name(idx))
		if joint<0: return AABB()
		matrices.append(mesh.global_transform*rig.get_bone_global_pose(joint)*mesh.skin.get_bind_pose(idx))
	var bounds:=AABB()
	var first:=true
	for s in mesh.mesh.get_surface_count():
		var arr:=mesh.mesh.surface_get_arrays(s)
		var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var joints:PackedInt32Array=arr[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
		var stride:=int(joints.size()/vertices.size())
		for v in vertices.size():
			var pt:=Vector3.ZERO
			for k in stride:
				var i:=v*stride+k
				pt+=(matrices[joints[i]]*vertices[v])*weights[i]
			bounds=AABB(pt,Vector3.ZERO) if first else bounds.expand(pt)
			first=false
	return bounds
