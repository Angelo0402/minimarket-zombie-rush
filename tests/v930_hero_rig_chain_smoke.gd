extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(20).timeout.connect(func():quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing or not is_instance_valid(g.player): await physics_frame
	var rig:Skeleton3D=g.player.get_node("CharacterSkeleton")
	var parent:={"Pelvis":"","Spine":"Pelvis","Neck":"Spine","Head":"Neck"}
	for s in ["_L","_R"]:
		parent["Arm"+s]="Spine"
		parent["Forearm"+s]="Arm"+s
		parent["Hand"+s]="Forearm"+s
		parent["Leg"+s]="Pelvis"
		parent["Shin"+s]="Leg"+s
		parent["Foot"+s]="Shin"+s
	var ok:bool=g.district==1
	for k in parent:
		var i:=rig.find_bone(k)
		if i<0:quit(1);return
		var expected:= -1 if parent[k]=="" else rig.find_bone(parent[k])
		ok=ok and expected==rig.get_bone_parent(i)
	var hand:=rig.get_node("Visual_Hand_R") as BoneAttachment3D
	var gun:Node3D=g.pistol_mesh
	ok=ok and hand.bone_idx==rig.find_bone("Hand_R") and gun.get_parent()==hand
	var grip:=hand.global_transform.affine_inverse()*gun.global_transform
	var start:Vector3=g.player.position
	g.pistol_ammo=1
	g.stick=Vector2.UP
	g.fire()
	ok=ok and g.pistol_ammo==0
	var reloaded:=false
	var drift:=0.0
	for frame in 70:
		await physics_frame
		if not reloaded and g.fire_cd<=0:
			g.fire()
			reloaded=g.pistol_ammo==g.PISTOL_CAPACITY
		var offset:=hand.global_transform.affine_inverse()*gun.global_transform
		drift=maxf(drift,offset.origin.distance_to(grip.origin))
		ok=ok and offset.is_finite() and offset.origin.distance_to(grip.origin)<0.001
		for i in rig.get_bone_count():
			ok=ok and rig.get_bone_global_pose(i).is_finite()
	g.stick=Vector2.ZERO
	ok=ok and reloaded and g.player.position.distance_to(start)>.2
	print("RIG_CHAIN checked=",parent.size()," max_grip_drift=",drift," reloaded=",reloaded," pass=",ok)
	quit(0 if ok else 1)
