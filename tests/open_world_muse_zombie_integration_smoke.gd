extends SceneTree

var checks: Dictionary = {}
const DT := 1.0/60.0

func _initialize()->void:
	call_deferred("run")

func finish()->void:
	print("MUSE_DIRECTOR_QA ",JSON.stringify(checks))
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

func body_ok(a:Node3D,rig:Skeleton3D,mesh:MeshInstance3D)->bool:
	var count:=0
	for n in a.find_children("*","MeshInstance3D",true,false):
		if n.is_visible_in_tree():count+=1
	var box:AABB=a.get_meta("walker_idle_bounds",AABB())
	return count==1 and a.get_meta("muse_zombie",false) and mesh.is_visible_in_tree() and mesh.skin!=null and mesh.get_node_or_null(mesh.skeleton)==rig and rig.get_bone_count()==23 and box.size.y>1. and box.size.y<=1.701 and box.size.x<1.50 and box.size.z<1.15

func run()->void:
	
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	await verify_window(g)
	g.set_process(false)
	for a in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.d1_boarded_entry.release_route()
	g.wave_queue.assign(["runner"])
	g.horde_spawned=0
	g.horde_delay=0
	g.horde_seen_waits=0
	g.player.position=Vector3(0,0,90)
	g.camera.look_at_from_position(Vector3(0,2.5,89),Vector3(0,1,102),Vector3.UP)
	g.update_horde(1)
	checks.title_play_open_world=g.endless_open_world
	checks.one_north_runner=g.wave_actors.size()==1
	if not checks.one_north_runner: finish();return
	var a:Node3D=g.wave_actors[0]
	checks.rig_installed=a.has_meta("walker_rig")
	if not checks.rig_installed: finish();return
	var rig:Skeleton3D=a.get_meta("walker_rig")
	var mesh:MeshInstance3D=a.get_meta("walker_mesh")
	var visible_meshes:=0
	for node in a.find_children("*","MeshInstance3D",true,false):
		if node.is_visible_in_tree(): visible_meshes+=1
	checks.single_weighted_mesh=body_ok(a,rig,mesh) and mesh.skin!=null and mesh.get_node(mesh.skeleton)==rig and rig.get_bone_count()==23
	checks.first_female=String(a.get_meta("walker_model_path")).ends_with("repartidora_freezer.glb")
	var start:=a.position
	var pose:=snapshot(rig)
	var walk_joints:=0
	for i in 30:
		g.process_wave(DT)
		if start.distance_to(a.position)>0.03: walk_joints=maxi(walk_joints,changed(rig,pose))
	checks.runner_authority=a.get_meta("kind")=="runner" and a.get_meta("hp")==2 and is_equal_approx(float(a.get_meta("speed")),2.52) and is_equal_approx(a.scale.y,.91)
	checks.natural_run=start.distance_to(a.position)>0.05 and walk_joints>=3
	checks.authored_run=a.get_meta("walker_player").assigned_animation==&"Run"
	var gait_pose:=snapshot(rig)
	var phase:float=a.get_meta("walker_cycle",0.)
	preload("res://levels/open_world_walker_motion.gd").pose(a,&"Walk",phase)
	checks.distinct_stride=changed(rig,gait_pose)>=3
	var speed:float=a.get_meta("speed")
	a.set_meta("speed",0.)
	g.process_wave(DT)
	checks.stopped_idle=a.get_meta("walker_clip","")=="Idle"
	a.set_meta("speed",speed)
	g.player.position=a.position+Vector3(0,0,.72)
	a.set_meta("swing",0.0)
	var hp:int=g.health
	var punch_joints:=0
	var punch_base:Array[Quaternion]=[]
	for i in 60:
		g.process_wave(DT)
		if a.get_meta("walker_clip","")=="Punch":
			if punch_base.is_empty(): punch_base=snapshot(rig)
			punch_joints=maxi(punch_joints,changed(rig,punch_base))
	checks.attack_articulates=punch_joints>=2
	checks.one_contact=g.health==hp-8
	var kills:int=g.enemies_downed
	var cash:int=g.money
	g.hit_wave_enemy(a,a.position+Vector3.UP,999)
	g.hit_wave_enemy(a,a.position+Vector3.UP,999)
	checks.native_single_kill=g.enemies_downed==kills+1 and not g.wave_actors.has(a)
	for i in 85: await process_frame
	g.process_wave(DT)
	g.process_wave(DT)
	checks.single_payout=g.money==cash+10
	# Another genuine director spawn at slot 1; exercise the actual grenade converter.
	g.wave=6
	g.wave_queue.assign(["runner"])
	g.horde_spawned=1
	g.horde_delay=0
	g.horde_seen_waits=0
	g.wave_delay=-1.0
	g.player.position=Vector3(0,0,90)
	g.camera.look_at_from_position(Vector3(0,2.5,89),Vector3(0,1,102),Vector3.UP)
	g.update_horde(1.)
	checks.second_runner=g.wave_actors.size()==1
	if not checks.second_runner: finish();return
	var b:Node3D=g.wave_actors[0]
	checks.second_male=String(b.get_meta("walker_model_path","")).ends_with("/cajero_nocturno.glb")
	if not checks.second_male: finish();return
	var old_mount:Node3D=b.get_meta("walker_visual")
	var pre_kills:int=g.enemies_downed
	b.position=Vector3(0,0,84.3)
	g.yaw=0.
	var blasts:int=g.fx.blasts
	g.throw_grenade()
	for t in 65:
		await process_frame
		if g.fx.blasts>blasts: break
	checks.same_actor_crawler=g.fx.blasts==blasts+1 and g.wave_actors.has(b) and b.has_meta("crawler") and b.get_meta("hp")==2 and g.enemies_downed==pre_kills
	checks.crawler_weighted=b.has_meta("walker_visual") and is_instance_valid(old_mount) and b.get_meta("walker_visual")==old_mount and old_mount.is_visible_in_tree() and not b.get_node("CharacterSkeleton").is_visible_in_tree() and body_ok(b,b.get_meta("walker_rig"),b.get_meta("walker_mesh"))
	for old in g.wave_actors: old.queue_free()
	g.wave_actors.clear()
	g.wave_queue.assign(["walker"])
	g.horde_spawned=2
	g.horde_delay=0.
	g.horde_seen_waits=0
	g.wave_delay=-1.
	root.size=Vector2i(1560,720)
	g.player.position=Vector3(0,0,90)
	g.camera.look_at_from_position(Vector3(0,38,90),Vector3(0,0,90),Vector3.FORWARD)
	for tries in 4:
		g.update_horde(1.)
		if g.wave_actors.size(): break
	checks.visible_site=g.wave_actors.size()==1
	if not checks.visible_site: finish();return
	var c:Node3D=g.wave_actors[0]
	checks.visible_weighted=c.has_meta("walker_rig") and c.has_meta("d1_ground_elapsed")
	if not checks.visible_weighted:finish();return
	var ground_rig:Skeleton3D=c.get_meta("walker_rig")
	var pre_entry_hp:int=c.get_meta("hp")
	var protected_ticks:=0
	while c.has_meta("d1_ground_elapsed") and protected_ticks<90:
		g.hit_wave_enemy(c,c.position,999)
		g.process_wave(DT)
		protected_ticks+=1
	var end:=c.position
	g.process_wave(DT)
	checks.same_protected_runner=protected_ticks==68 and c.get_meta("hp")==pre_entry_hp and c.get_meta("walker_rig")==ground_rig and c.position.distance_to(end)>.001
	for i in 5:g.process_wave(DT)
	checks.authored_walk=c.get_meta("walker_player").assigned_animation==&"Walk"
	print("protected ticks=",protected_ticks)
	print("RUNNER joint counts walk=",walk_joints," punch=",punch_joints," visible=",visible_meshes)
	finish()

func verify_window(g)->void:
	var window=g.d1_boarded_entry
	for i in 120:
		if is_instance_valid(window.actor):break
		await process_frame
	var actor:Node3D=window.actor
	checks.window_muse=is_instance_valid(actor) and actor.get_meta("muse_zombie",false)
	if not checks.window_muse:return
	var rig:Skeleton3D=actor.get_meta("walker_rig")
	var shifts:=[0.,0.,0.,0.]
	var joints:=["upper_arm_L","upper_arm_R","shin_L","shin_R"]
	var reference:Dictionary={}
	var initial:int=window.boards
	g.player.position=Vector3(-2.5,0,4.)
	for i in 520:
		if window.actor!=actor:break
		await process_frame
		if window.actor==actor and actor.get_meta("d1_window_crossing",false):
			for j in joints.size():
				var pose:=rig.get_bone_pose_rotation(rig.find_bone(joints[j]))
				if not reference.has(j):reference[j]=pose
				shifts[j]=maxf(shifts[j],pose.angle_to(reference[j]))
	checks.window_same_actor=initial==3 and window.boards==0 and window.actor!=actor and g.wave_actors.count(actor)==1 and body_ok(actor,rig,actor.get_meta("walker_mesh"))
	checks.window_skeletal=shifts.min()>.02
	print("window four joints ",shifts)
