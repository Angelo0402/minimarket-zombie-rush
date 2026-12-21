extends RefCounted
## Offline derivative of a live player rig. Caller owns the returned skeleton.
## Deliberately read rests rather than sampling a locomotion or shooting frame.

static func build(source: Skeleton3D) -> Skeleton3D:
	if source == null:
		return null
	for side in ["L", "R"]:
		for part in ["Arm_", "Forearm_", "Hand_"]:
			if source.find_bone(part + side) < 0:
				return null
	var result := Skeleton3D.new()
	result.name = "HeroTRest"
	for i in range(source.get_bone_count()):
		result.add_bone(source.get_bone_name(i))
	for i in range(source.get_bone_count()):
		result.set_bone_parent(i, source.get_bone_parent(i))
		result.set_bone_rest(i, source.get_bone_rest(i))
	for side in ["L", "R"]:
		var s := -1.0 if side == "L" else 1.0
		var shoulder := source.find_bone("Arm_" + side)
		var elbow := source.find_bone("Forearm_" + side)
		var wrist := source.find_bone("Hand_" + side)
		var pivot := source.get_bone_global_rest(shoulder).origin
		pivot.y += 0.21
		var facing := Basis(Vector3.UP, -s * PI * 0.5)
		for joint in [shoulder, elbow, wrist]:
			var dist := 0.0 if joint == shoulder else (0.18 if joint == elbow else 0.335)
			# The source upper sleeve follows a lowered shoulder; the
			# source forearm already points forward. Orient them separately.
			var joint_basis := facing
			if joint == shoulder:
				var sleeve_axis := Vector3(s * 0.128, -0.193, -0.14).normalized()
				joint_basis = Basis(Quaternion(sleeve_axis, Vector3.RIGHT * s))
			var global_rest := Transform3D(joint_basis, pivot + Vector3.RIGHT * s * dist)
			var parent_id := result.get_bone_parent(joint)
			var local_rest := result.get_bone_global_rest(parent_id).affine_inverse() * global_rest if parent_id >= 0 else global_rest
			result.set_bone_rest(joint, local_rest)
	result.reset_bone_poses()
	return result
