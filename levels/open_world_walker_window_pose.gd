extends RefCounted
## No independent route clock: the barricade owns board beats and traversal.
const Motion := preload("res://levels/open_world_walker_motion.gd")

static func apply(actor: Node3D, route, dt: float) -> void:
	if not actor.has_meta(&"walker_player") or actor.get_meta(&"walker_dead",false): return
	if route.phase == 0:
		if actor.position.distance_to(route.OUTSIDE) > .012:
			Motion.tick(actor,dt)
		elif not route.busy:
			Motion.pose(actor,&"Punch",clampf(route.beat / route.BOARD_HIT,0.,1.))
		return
	var f := clampf(route.beat / route.CLIMB_TIME,0.,1.)
	var rig := actor.get_meta(&"walker_rig") as Skeleton3D
	Motion.pose(actor,&"Idle",0.)
	if not rig.has_meta(&"window_neutral"):
		var base: Array[Quaternion] = []
		for i in rig.get_bone_count(): base.append(rig.get_bone_pose_rotation(i))
		rig.set_meta(&"window_neutral",base)
	var s := sin(PI*f)
	var lead := s*(1.-smoothstep(.2,.72,f))
	var trail := s*smoothstep(.22,.75,f)
	var bends := {
		"Abdomen":Vector3(23.*s,0.,0.), "Torso":Vector3(12.*s,10.*(lead-trail),0.),
		"Neck":Vector3(-17.*s,0.,0.),
		"UpperArm.L":Vector3(-52.*s,0.,10.*s),"UpperArm.R":Vector3(-45.*s,0.,-9.*s),
		"LowerArm.L":Vector3(-38.*lead,0.,0.),"LowerArm.R":Vector3(-35.*trail,0.,0.),
		"UpperLeg.L":Vector3(-67.*lead,0.,0.),"UpperLeg.R":Vector3(-63.*trail,0.,0.),
		"LowerLeg.L":Vector3(88.*lead,0.,0.),"LowerLeg.R":Vector3(82.*trail,0.,0.)
	}
	var base: Array = rig.get_meta(&"window_neutral")
	for key in bends:
		var i := rig.find_bone(key)
		if i >= 0:
			var q: Quaternion = base[i]
			var angle: Vector3 = bends[key]
			rig.set_bone_pose_rotation(i,(q*Quaternion.from_euler(angle*PI/180.)).normalized())

static func release(actor: Node3D) -> void:
	if not actor.has_meta(&"walker_player") or actor.get_meta(&"walker_dead",false): return
	Motion.pose(actor,&"Idle",0.)
	var rig := actor.get_meta(&"walker_rig") as Skeleton3D
	if rig.has_meta(&"window_neutral"):
		var base: Array = rig.get_meta(&"window_neutral")
		for i in rig.get_bone_count(): rig.set_bone_pose_rotation(i,base[i])
		rig.remove_meta(&"window_neutral")
	actor.set_meta(&"walker_last_position",Vector2(actor.position.x,actor.position.z))
	actor.set_meta(&"walker_cycle",0.)
