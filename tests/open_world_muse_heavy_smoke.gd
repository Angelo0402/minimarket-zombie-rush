extends "res://tests/open_world_endless_title_smoke.gd"
## Actual Play and horde director; stage the wave and packet timing, never the model.
const DT:=1./60.
var checks:Dictionary={}
func done()->void:
	print("MUSE_HEAVY_QA ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
func rotations(rig:Skeleton3D)->Array:
	var out:=[]
	for i in rig.get_bone_count():out.append(rig.get_bone_pose_rotation(i))
	return out
func changed(rig:Skeleton3D,base:Array)->int:
	var count:=0
	for i in base.size():
		if rig.get_bone_pose_rotation(i).angle_to(base[i])>.02:count+=1
	return count

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	checks.real_play=g.is_open_world_run() and g.district==1
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.d1_boarded_entry.release_route()
	g.wave=3
	g.wave_delay=-1.
	g.wave_queue.assign(["brute","brute"])
	g.horde_spawned=0
	for slot in 2:
		g.player.position=Vector3(0,0,90.+slot*10.)
		g.camera.look_at_from_position(g.player.position+Vector3(0,2.5,-1),g.player.position+Vector3(0,1,12),Vector3.UP)
		g.horde_delay=0.
		g.update_horde(1.)
		if g.wave_actors.size()!=1:
			checks.director_spawn=false;done();return
		var a:Node3D=g.wave_actors[0]
		var rig:=a.get_meta("walker_rig",null) as Skeleton3D
		var mesh:=a.get_meta("walker_mesh",null) as MeshInstance3D
		var key:="slot%d_"%slot
		checks[key+"ordinary_weighted"]=rig!=null and mesh!=null and rig.get_bone_count()==23 and mesh.skin!=null and mesh.get_node_or_null(mesh.skeleton)==rig and not a.has_meta("street_boss") and a.get_meta("kind")=="brute"
		if not checks[key+"ordinary_weighted"]:done();return
		var guard:=rig.get_node_or_null("HeavyChestHarness") as BoneAttachment3D
		var plate:=rig.get_node_or_null("HeavyChestHarness/SalvagedPlateYoke") as MeshInstance3D
		var visible:=[]
		for n in a.find_children("*","MeshInstance3D",true,false):
			if n.is_visible_in_tree():visible.append(n)
		checks[key+"no_legacy_body"]=guard!=null and guard.bone_name==&"chest" and plate!=null and visible.size()==2 and mesh in visible and plate in visible and not a.get_node("CharacterSkeleton").is_visible_in_tree()
		checks[key+"slot"]=str(a.get_meta("walker_model_path")).ends_with(["repartidora_freezer.glb","cajero_nocturno.glb"][slot])
		checks[key+"native_stats"]=a.scale.is_equal_approx(Vector3.ONE*1.54) and a.get_meta("hp")==8 and is_equal_approx(a.get_meta("speed"),.87)
		g.horde_delay=1000.
		for i in 100:
			if not a.has_meta("d1_ground_elapsed"):break
			g.process_wave(DT)
		var start:=a.position
		var gait:=rotations(rig)
		for i in 30:g.process_wave(DT)
		var ap:=a.get_meta("walker_player") as AnimationPlayer
		checks[key+"walk"]=a.position.distance_to(start)>.02 and changed(rig,gait)>=2 and ap.assigned_animation==&"Walk"
		g.player.position=a.position+Vector3(0,0,1.42)
		a.set_meta("swing",0.)
		g.process_wave(DT)
		checks[key+"outside_reach"]=float(a.get_meta("attack"))<0.
		g.player.position=a.position+Vector3(0,0,1.39)
		g.process_wave(DT)
		checks[key+"inside_reach"]=is_zero_approx(a.get_meta("attack"))
		var hp:int=g.health
		var attack_pose:=rotations(rig)
		for i in 44:g.process_wave(DT)
		checks[key+"attack"]=ap.assigned_animation==&"Attack" and changed(rig,attack_pose)>=2 and g.health==hp
		g.process_wave(.743-float(a.get_meta("attack")))
		checks[key+"pre743"]=g.health==hp
		g.process_wave(.00101)
		checks[key+"contact744"]=g.health==hp-23
		g.player.position=a.position+Vector3(0,0,3.)
		for i in 35:g.process_wave(DT)
		checks[key+"single_contact"]=g.health==hp-23
		g.hit_wave_enemy(a,a.position+Vector3.UP,1)
		g.process_wave(DT)
		checks[key+"hit"]=a.get_meta("hp")==7 and ap.assigned_animation==&"Hit"
		var cash:int=g.money
		var kills:int=g.enemies_downed
		g.hit_wave_enemy(a,a.position+Vector3.UP,999)
		g.hit_wave_enemy(a,a.position+Vector3.UP,999)
		g.player.position=a.position
		for i in 65:await process_frame
		g.process_wave(DT)
		checks[key+"reward"]=g.money==cash+25 and g.enemies_downed==kills+1 and not g.wave_actors.has(a)
	g.process_wave(g.wave_delay+.01)
	checks.next_round=g.wave==4 and current_scene==g and not g.changing_map
	# Seed next boundary only; R11 start reserves and spawns the production boss.
	g.wave=10
	g.wave_delay=.01
	g.process_wave(.011)
	g.horde_delay=0.
	g.update_horde(1.)
	var found:=false
	for a in g.wave_actors:
		if a.has_meta("street_boss"):
			var rig:=a.get_meta("boss_rig",null) as Skeleton3D
			found=rig!=null and rig.get_bone_count()==66 and a.get_meta("hp")==28 and not a.has_meta("muse_zombie")
	checks.r11_foreman_distinct=found
	done()
