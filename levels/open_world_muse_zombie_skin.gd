extends RefCounted
const PATHS:=["res://art/zombies/muse/repartidora_freezer.glb","res://art/zombies/muse/cajero_nocturno.glb"]
const ALIASES:={"Torso":"chest","Abdomen":"spine","Head":"head","Neck":"neck","UpperArm.L":"upper_arm_L","UpperArm.R":"upper_arm_R","LowerArm.L":"forearm_L","LowerArm.R":"forearm_R","UpperLeg.L":"thigh_L","UpperLeg.R":"thigh_R","LowerLeg.L":"shin_L","LowerLeg.R":"shin_R","Foot.L":"foot_L","Foot.R":"foot_R"}
const CLIPS:={&"Idle":&"Idle",&"Walk":&"Walk",&"Run":&"Run",&"Punch":&"Attack",&"RecieveHit":&"Hit",&"Defeat":&"Death"}
static func equip(a:Node3D,heavy:=false)->bool:
	var path:String=PATHS[posmod(int(a.get_meta("alarm_slot",0)),2)]
	if not a.is_inside_tree() or not ResourceLoader.exists(path):return false
	var packed:=load(path) as PackedScene
	if not packed:return false
	var src:=packed.instantiate() as Node3D
	var rigs:=src.find_children("*","Skeleton3D",true,false)
	var players:=src.find_children("*","AnimationPlayer",true,false)
	if rigs.size()!=1 or players.size()!=1:
		src.free()
		return false
	var rig:=rigs[0] as Skeleton3D
	var player:=players[0] as AnimationPlayer
	if rig.get_bone_count()!=23:
		src.free()
		return false
	for k in ALIASES.values():
		if rig.find_bone(k)<0:
			src.free()
			return false
	for c in CLIPS.values():
		if not player.has_animation(c):
			src.free()
			return false
	var prev:={}
	for old in a.find_children("*","MeshInstance3D",true,false):prev[old]=old.visible
	var legacy:=a.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if not legacy:
		src.free()
		return false
	prev[legacy]=legacy.visible
	var mount:=Node3D.new()
	mount.name="WalkerWeightedVisual"
	mount.hide()
	a.add_child(mount)
	mount.add_child(src)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Idle")
	player.advance(0.)
	rig.force_update_all_bone_transforms()
	var mesh:=preload("res://levels/open_world_muse_zombie_batch.gd").combine(src,rig) as MeshInstance3D
	if not mesh or not mesh.skin or mesh.get_node_or_null(mesh.skeleton)!=rig:
		mount.free()
		return false
	mount.remove_child(src)
	var box:=preload("res://levels/open_world_boss_skin.gd")._skinned_bounds(mesh,StringName("muse_idle:"+path))
	if not box.size.is_finite() or box.size.y<.5 or box.size.y>2.5:
		src.free()
		mount.free()
		return false
	var scale_factor:=minf(1.,1.70/box.size.y)
	src.scale*=scale_factor
	src.position-=Vector3(box.get_center().x,box.position.y,box.get_center().z)*scale_factor
	mount.add_child(src)
	if heavy:
		# Fit the weighted art only; actor scale and authoritative hit regions stay native.
		mount.scale=Vector3(.92,1.06,.90) if path==PATHS[0] else Vector3(1.15,1.,.89)
		if not preload("res://levels/open_world_muse_heavy_style.gd").apply(src,rig,mesh,int(a.get_meta("alarm_slot",0))):
			mount.free()
			return false
		a.set_meta(&"muse_heavy",true)
	for old in prev:old.hide()
	for pair in [["walker_visual",mount],["walker_mesh",mesh],["walker_rig",rig],["walker_player",player],["walker_clips",CLIPS],["walker_model_path",path],["walker_previous_visibility",prev],["walker_bone_aliases",ALIASES],["muse_zombie",true],["walker_idle_bounds",AABB(Vector3(-box.size.x*.5,0,-box.size.z*.5)*scale_factor*mount.scale,box.size*scale_factor*mount.scale)]]: a.set_meta(pair[0],pair[1])
	player.play("Idle")
	player.advance(0.)
	# Seed gait phase per actor so the horde does not step in lockstep.
	if not a.has_meta("walker_cycle"): a.set_meta("walker_cycle",fposmod(float(a.get_meta("alarm_slot",0))*0.37,1.0))
	if a.has_meta("d1_ground_elapsed"):preload("res://levels/open_world_walker_ground_pose.gd").apply(a,0.)
	mount.show()
	return true
