extends RefCounted
## Visual-only construction uniform for the already-authored rooftop brute.
## It uses existing Skeleton3D attachment nodes, so all previously approved
## movement, damage, and fall states remain unchanged.

static func equip(game:Node3D,actor:Node3D)->void:
	var head:=actor.get_node_or_null("CharacterSkeleton/Visual_Head") as Node3D
	var torso:=actor.get_node_or_null("CharacterSkeleton/Visual_Spine") as Node3D
	if not is_instance_valid(head) or not is_instance_valid(torso):
		return
	var yellow:Material=game.mat(Color("#ffbc2b"),0.55,0.18)
	var deep_yellow:Material=game.mat(Color("#d98822"),0.76,0.10)
	var orange:Material=game.mat(Color("#ee6d2c"),0.84,0.15)
	var reflective:Material=game.mat(Color("#eadfc0"),0.72,0.28)
	var green:Material=game.mat(Color("#7dae43"),0.85)
	var deep_green:Material=game.mat(Color("#628235"),0.88)
	game.box(head,Vector3(0,0.405,0.04),Vector3(0.68,0.095,0.64),deep_yellow)
	game.box(head,Vector3(0,0.508,0.015),Vector3(0.60,0.19,0.54),yellow)
	game.box(head,Vector3(0,0.617,0.015),Vector3(0.45,0.075,0.45),yellow)
	game.box(head,Vector3(0,0.388,0.311),Vector3(0.59,0.075,0.19),yellow)
	for x in [-0.16,0.16]:
		game.box(head,Vector3(x,0.64,0.025),Vector3(0.067,0.06,0.46),deep_yellow)
	for s in [-1.0,1.0]:
		var x:float=float(s)
		game.box(torso,Vector3(x*0.241,0.93,0.185),Vector3(0.178,0.55,0.067),orange)
		game.box(torso,Vector3(x*0.239,0.93,-0.184),Vector3(0.18,0.55,0.067),orange)
		game.box(torso,Vector3(x*0.273,0.91,0.225),Vector3(0.076,0.53,0.019),reflective)
		game.box(torso,Vector3(x*0.273,0.91,-0.226),Vector3(0.076,0.53,0.019),reflective)
		var hand:=actor.get_node_or_null("CharacterSkeleton/Visual_Arm_L" if s<0.0 else "CharacterSkeleton/Visual_Arm_R") as Node3D
		if is_instance_valid(hand):
			game.box(hand,Vector3(0,-0.34,0.015),Vector3(0.255,0.24,0.255),deep_green)
			game.box(hand,Vector3(0,-0.475,0.037),Vector3(0.322,0.205,0.295),green)
	game.box(torso,Vector3(0,0.685,-0.219),Vector3(0.58,0.062,0.02),reflective)
