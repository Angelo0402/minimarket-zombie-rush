extends RefCounted
## Visual-only construction uniform for the already-authored rooftop brute.
## It uses existing Skeleton3D attachment nodes, so all previously approved
## movement, damage, and fall states remain unchanged.
## Night modelos arte PRUEBA: hardhat/vest/hands are rounded primitives.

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
	game.part(head,Vector3(0,0.405,0.04),Vector3(0.70,0.10,0.66),deep_yellow,"cylinder")
	game.part(head,Vector3(0,0.50,0.015),Vector3(0.62,0.34,0.56),yellow)
	game.part(head,Vector3(0,0.63,0.015),Vector3(0.42,0.16,0.42),yellow)
	game.part(head,Vector3(0,0.39,0.32),Vector3(0.56,0.06,0.30),yellow,"cylinder",Vector3(0.08,0,0))
	for x in [-0.16,0.16]:
		game.part(head,Vector3(x,0.65,0.025),Vector3(0.07,0.07,0.44),deep_yellow,"capsule",Vector3(PI/2,0,0))
	for s in [-1.0,1.0]:
		var x:float=float(s)
		game.part(torso,Vector3(x*0.241,0.93,0.185),Vector3(0.19,0.56,0.08),orange)
		game.part(torso,Vector3(x*0.239,0.93,-0.184),Vector3(0.19,0.56,0.08),orange)
		game.part(torso,Vector3(x*0.273,0.91,0.225),Vector3(0.08,0.53,0.03),reflective,"capsule")
		game.part(torso,Vector3(x*0.273,0.91,-0.226),Vector3(0.08,0.53,0.03),reflective,"capsule")
		var hand:=actor.get_node_or_null("CharacterSkeleton/Visual_Arm_L" if s<0.0 else "CharacterSkeleton/Visual_Arm_R") as Node3D
		if is_instance_valid(hand):
			game.part(hand,Vector3(0,-0.34,0.015),Vector3(0.26,0.26,0.26),deep_green)
			game.part(hand,Vector3(0,-0.48,0.037),Vector3(0.33,0.24,0.30),green)
	game.part(torso,Vector3(0,0.685,-0.219),Vector3(0.58,0.07,0.035),reflective,"capsule",Vector3(0,0,PI/2))
