extends SceneTree
const Motion=preload("res://zombie_motion.gd")

func _initialize()->void:
	call_deferred("run")

func check_glb(actor:Node3D)->bool:
	# GLB zombies carry their own Skeleton3D + AnimationPlayer, no drivers.
	var body:=actor.get_node_or_null("Body") as Node3D
	if body==null or not bool(actor.get_meta("is_glb",false)):
		return false
	var ap:=body.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var sk:=body.find_child("Skeleton3D",true,false) as Skeleton3D
	return ap!=null and sk!=null and sk.get_bone_count()>15 and ap.is_playing()

func check_actor(actor:Node3D)->bool:
	var rig:Skeleton3D=actor.get_node("CharacterSkeleton")
	if rig.get_bone_count()!=15:
		return false
	for key in ["Spine","Leg_L","Leg_R"]:
		if rig.get_bone_parent(rig.find_bone(key))!=rig.find_bone("Pelvis"):
			return false
	for key in ["Head","Arm_L","Arm_R"]:
		if rig.get_bone_parent(rig.find_bone(key))!=rig.find_bone("Spine"):
			return false
	for side in ["L","R"]:
		if rig.get_bone_parent(rig.find_bone("Forearm_"+side))!=rig.find_bone("Arm_"+side):
			return false
		if rig.get_bone_parent(rig.find_bone("Hand_"+side))!=rig.find_bone("Forearm_"+side):
			return false
		if rig.get_bone_parent(rig.find_bone("Shin_"+side))!=rig.find_bone("Leg_"+side):
			return false
		if rig.get_bone_parent(rig.find_bone("Foot_"+side))!=rig.find_bone("Shin_"+side):
			return false
	for key in ["Spine","Head","Arm_L","Arm_R","Leg_L","Leg_R","Forearm_L","Forearm_R","Hand_L","Hand_R","Shin_L","Shin_R","Foot_L","Foot_R"]:
		var attachment:BoneAttachment3D=rig.get_node("Visual_"+key)
		if attachment.bone_idx!=rig.find_bone(key) or attachment.get_child_count()==0:
			return false
		if not attachment.transform.is_equal_approx(rig.get_bone_global_pose(attachment.bone_idx)):
			return false
	return true

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	var hero:Node3D=g.player
	g.spawn_wave_actor("walker",Vector3(0,0,15),0)
	g.spawn_wave_actor("runner",Vector3(2,0,15),1)
	g.spawn_wave_actor("brute",Vector3(-2,0,15),2)
	var actors: Array[Node3D]=[hero]
	var zombies: Array[Node3D]=[]
	zombies.append_array(g.wave_actors.slice(-3))
	await process_frame
	await process_frame
	var bind_checks:Array[bool]=[]
	var pose_before:Array[Transform3D]=[]
	bind_checks.append(check_actor(hero))
	var hero_sk:Skeleton3D=hero.get_node("CharacterSkeleton")
	pose_before.append(hero_sk.get_node("Visual_Leg_L").transform)
	for z in zombies:
		bind_checks.append(check_glb(z))
	var weapon:Node3D=g.pistol_mesh
	var hand:BoneAttachment3D=weapon.get_parent()
	var in_place:bool=weapon.global_position.is_equal_approx(hero.to_global(Vector3(0.43,1.03,-0.34)))
	var mounts:bool=hand.name=="Visual_Arm_R" and g.rifle_mesh.get_parent()==hand
	for candidate in g.special_meshes.values():
		mounts=mounts and candidate.get_parent()==hand
	var weapon_before:=weapon.global_transform
	hero.get_node("Body/ArmR").rotate_x(0.25)
	g.tick=0.14
	g.walk(hero,1.0)
	for z in zombies:
		z.set_meta("impact_direction",Vector2(0.4,0.9))
		Motion.animate(z,z.get_meta("kind"),1.0,0.22,0.35,0.1)
	await process_frame
	await process_frame
	var pose_checks:Array[bool]=[]
	var rig:Skeleton3D=hero.get_node("CharacterSkeleton")
	var leg:BoneAttachment3D=rig.get_node("Visual_Leg_L")
	pose_checks.append(not leg.transform.is_equal_approx(pose_before[0]) and check_actor(hero))
	for z in zombies:
		# GLB flinch: model root leans and clip speed is driven, not fixed.
		pose_checks.append(z.get_node("Body").rotation.length()>0.05 and float(z.get_meta("glb_anim_speed",0.0))>0.0 and check_glb(z))
	var weapon_follows:=not weapon.global_transform.is_equal_approx(weapon_before)
	var weapon_tracks:=weapon.transform.is_equal_approx(hand.global_transform.affine_inverse()*weapon.global_transform)
	print("SKELETON hero/walker/runner/brute=",bind_checks," pose motion=",pose_checks," weapons=",mounts," initial muzzle mount=",in_place," follow=",weapon_follows," track=",weapon_tracks)
	quit(0 if not bind_checks.has(false) and not pose_checks.has(false) and mounts and in_place and weapon_follows and weapon_tracks else 1)
