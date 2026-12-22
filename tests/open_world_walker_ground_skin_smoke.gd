extends SceneTree

var checks: Dictionary = {}
const DT := 1.0/60.0

func _initialize()->void:
	call_deferred("run")

func finish()->void:
	print("WALKER_GROUND_QA ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)

func snapshot(rig:Skeleton3D)->Array[Quaternion]:
	var result:Array[Quaternion]=[]
	for i in rig.get_bone_count(): result.append(rig.get_bone_pose_rotation(i))
	return result

func changed(rig:Skeleton3D, reference:Array[Quaternion])->int:
	var n:=0
	for i in rig.get_bone_count():
		if rig.get_bone_pose_rotation(i).angle_to(reference[i])>0.025: n+=1
	return n

const Ground := preload("res://levels/d1_ground_emergence.gd")
var dirt_events := 0

func observe(n:Node)->void:
	if n is Node3D and n.name=="BrokenStreetSurface": dirt_events+=1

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
	root.size=Vector2i(1560,720)
	checks.title_play=g.endless_open_world
	node_added.connect(observe)
	for slot in 2:
		for old in g.wave_actors: old.queue_free()
		g.wave_actors.clear()
		g.d1_boarded_entry.release_route()
		g.d1_boarded_entry.routed_wave=-1
		g.ground_routed_wave=-1
		g.wave_queue.assign(["walker"])
		g.horde_spawned=slot
		g.horde_delay=0
		g.horde_seen_waits=0
		g.wave_delay=-1.0
		g.player.position=Vector3(0,0,90)
		g.camera.look_at_from_position(Vector3(0,38,90),Vector3(0,0,90),Vector3.FORWARD)
		for tries in 4:
			g.update_horde(1.0)
			if g.wave_actors.size(): break
		var key:=("female" if slot==0 else "male")+"_"
		checks[key+"native_spawn"]=g.wave_actors.size()==1
		if not checks[key+"native_spawn"]: finish();return
		var a:Node3D=g.wave_actors[0]
		checks[key+"weighted"]=a.has_meta("walker_rig") and a.has_meta(Ground.ACTIVE) and String(a.get_meta("walker_model_path","")).ends_with("repartidora_freezer.glb" if slot==0 else "/cajero_nocturno.glb")
		if not checks[key+"weighted"]: finish();return
		var rig:Skeleton3D=a.get_meta("walker_rig")
		var mesh:MeshInstance3D=a.get_meta("walker_mesh")
		checks[key+"one_body"]=preload("res://tests/open_world_zombie_roster_expanded_smoke.gd").body_ok(a,rig,mesh) and mesh.is_visible_in_tree() and mesh.get_node_or_null(mesh.skeleton)==rig
		var start:=a.global_position
		var bb:=_world_skin_box(mesh,rig)
		var wardrobe:=rig.get_node_or_null("DistrictWardrobe")
		var outfit_bounds:AABB=wardrobe.get_child(0).global_transform*wardrobe.get_child(0).get_aabb() if wardrobe and wardrobe.get_child_count() else AABB(Vector3(0,-99,0),Vector3.ZERO)
		checks[key+"starts_hidden"]=bb.size.y>0.6 and bb.end.y<start.y and outfit_bounds.end.y<start.y
		var pose:=snapshot(rig)
		var max_changed:=0
		var hp:int=a.get_meta("hp")
		var health:int=g.health
		var kills:int=g.enemies_downed
		var cash:int=g.money
		var dirt:=dirt_events
		var safe:=true
		for i in 68:
			safe=safe and a.has_meta(Ground.ACTIVE) and g.wave_actors.has(a)
			g.hit_wave_enemy(a,a.position+Vector3.UP,999)
			g.process_wave(DT)
			max_changed=maxi(max_changed,changed(rig,pose))
			safe=safe and a.global_position.is_equal_approx(start) and a.get_meta("hp")==hp and g.enemies_downed==kills and g.money==cash and g.health==health
		checks[key+"protected_1120ms"]=safe and not a.has_meta(Ground.ACTIVE)
		checks[key+"animated_joints"]=max_changed>=5
		checks[key+"one_dirt"]=dirt_events==dirt+1
		bb=_world_skin_box(mesh,rig)
		print(key," final_box=",bb," floor=",start.y)
		var end_pose:=snapshot(rig)
		var player:AnimationPlayer=a.get_meta("walker_player")
		player.seek(0.0,true,true)
		var neutral:=_world_skin_box(mesh,rig)
		checks[key+"standing"]=absf(bb.position.y-start.y)<0.002 and bb.size.y>1.55 and bb.size.y<1.72 # zombie10 knee-bent idle ~1.63 and bb.position.distance_to(neutral.position)<0.001 and bb.end.distance_to(neutral.end)<0.001 and changed(rig,end_pose)==0
		g.process_wave(DT)
		checks[key+"pursuit"]=a.global_position.distance_to(start)>0.001 and g.wave_actors.has(a)
		var prior_tokens:Array=g.drops.duplicate()
		g.hit_wave_enemy(a,a.position+Vector3.UP,999)
		g.hit_wave_enemy(a,a.position+Vector3.UP,999)
		for tick in 85: await process_frame
		var tokens:Array=g.drops.filter(func(item):return not prior_tokens.has(item) and item.has_meta("value"))
		checks[key+"single_coin"]=tokens.size()==1 and tokens[0].get_meta("value")==10 and g.money==cash
		if not checks[key+"single_coin"]: finish();return
		g.player.position=Vector3(tokens[0].position.x,0,tokens[0].position.z)
		g.process_wave(DT)
		g.process_wave(DT)
		print(key," cash=",g.money-cash," kills=",g.enemies_downed-kills)
		checks[key+"reward_once"]=g.enemies_downed==kills+1 and g.money==cash+10
		# Remove lingering dirt by its native cleanup before next observation.
		for tick in 300: await process_frame
	finish()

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
