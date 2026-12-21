extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	create_timer(20).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing or not is_instance_valid(g.player): await physics_frame
	var body:Node3D=g.player.get_node("Body")
	var base:=body.position
	var start:Vector3=g.player.position
	var count:int=g.flinch_count
	var hp:int=g.health
	g.hurt_player(0,start+Vector3.RIGHT)
	var valid:bool=g.flinch_count==count
	for dir in [Vector3.RIGHT,Vector3.FORWARD]:
		g.hurt_player(2,start + Basis(Vector3.UP,g.player.rotation.y)*dir)
		for i in 6: await physics_frame
		valid=valid and (body.position-base).dot(-dir)>0.012
		for i in 29: await physics_frame
		valid=valid and base.distance_to(body.position)<0.001
	valid=valid and hp-g.health==4 and g.flinch_count==count+2 and start.distance_to(g.player.position)<0.001
	var rig:Skeleton3D=g.player.get_node("CharacterSkeleton")
	var poses:Array[Quaternion]=[]
	for i in rig.get_bone_count(): poses.append(rig.get_bone_pose_rotation(i))
	g.player_dash.start(g,Vector3.FORWARD)
	var peak:=0.0
	for f in 9:
		await physics_frame
		for i in rig.get_bone_count():
			peak=maxf(peak,poses[i].angle_to(rig.get_bone_pose_rotation(i)))
	for i in 45: await physics_frame
	var drift:=0.0
	for i in rig.get_bone_count(): drift=maxf(drift,poses[i].angle_to(rig.get_bone_pose_rotation(i)))
	var travel:=start.distance_to(g.player.position)
	print("HERO_HIT valid=",valid," hp_delta=",hp-g.health)
	valid=valid and peak>0.04 and drift<0.03 and travel>1.0 and travel<2.3
	print("HERO_HIT_DASH peak=",peak," drift=",drift," travel=",travel," pass=",valid)
	quit(0 if valid else 1)
