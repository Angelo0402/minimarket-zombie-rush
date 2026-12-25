extends SceneTree
## Bake Operator locomotion extras onto the existing 42-bone rig.
## Upper body comes from the authored aim/strafe clips. Legs are keyed so
## planted-foot travel matches gameplay speed. Output is a shared library.

const Chars := preload("res://characters/angelo/angelo_characters.gd")
const OUT := "res://characters/operator/operator_loco_clips.res"
const MOTION := "res://operator_review/Operator_motion.glb"
const COPY_CLIPS := ["walk_backward", "run_backward", "walk_strafe_left",
	"walk_strafe_right", "run_strafe_left", "run_strafe_right"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var root: Node3D = Chars.spawn("operator_sand")
	if root == null:
		push_error("spawn failed")
		quit(1)
		return
	get_root().add_child(root)
	await process_frame
	var skel: Skeleton3D = Chars.skeleton_of(root)
	var anim: AnimationPlayer = Chars._find_anim(root)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var donor := _load_motion()
	if donor == null:
		push_error("motion donor failed")
		quit(1)
		return
	get_root().add_child(donor)
	await process_frame
	var donor_skel := _skel(donor)
	var donor_anim := _anim(donor)
	donor_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var lib := AnimationLibrary.new()
	for clip in COPY_CLIPS:
		if donor_anim.has_animation(clip):
			var copied: Animation = donor_anim.get_animation(clip).duplicate(true)
			copied.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(clip, copied)
			print("COPIED ", clip, " len=", copied.length)

	lib.add_animation("strafe_run_right", _bake_strafe(skel, anim, donor_skel, donor_anim, 1.0, 3.75, 0.34, false))
	lib.add_animation("strafe_run_left", _bake_strafe(skel, anim, donor_skel, donor_anim, -1.0, 3.75, 0.34, false))
	lib.add_animation("strafe_sprint_right", _bake_strafe(skel, anim, donor_skel, donor_anim, 1.0, 5.06, 0.28, true))
	lib.add_animation("strafe_sprint_left", _bake_strafe(skel, anim, donor_skel, donor_anim, -1.0, 5.06, 0.28, true))
	lib.add_animation("backpedal_run", _bake_backpedal(skel, anim, donor_skel, donor_anim, 3.75, 0.40))
	lib.add_animation("turn_left", _bake_turn(skel, anim, 1.0))
	lib.add_animation("turn_right", _bake_turn(skel, anim, -1.0))

	var err := ResourceSaver.save(lib, OUT)
	print("BAKE ", OUT, " err=", err, " clips=", lib.get_animation_list())
	quit(0 if err == OK else 1)

func _bake_strafe(skel: Skeleton3D, anim: AnimationPlayer, donor_skel: Skeleton3D,
		donor_anim: AnimationPlayer, side: float, speed: float, length: float, sprint: bool) -> Animation:
	var clip_name := "strafe_run_right" if side > 0.0 else "strafe_run_left"
	var source := "run_strafe_right" if side > 0.0 else "run_strafe_left"
	if not donor_anim.has_animation(source):
		source = "strafe_right" if side > 0.0 else "strafe_left"
	var frames := 18 if sprint else 20
	var stance := 0.54
	var travel := speed * length * stance
	var rest_y := 0.075
	var lift := 0.13 if sprint else 0.11
	var wide := 0.22 if sprint else 0.20
	return _bake_cycle(skel, anim, donor_skel, donor_anim, source, clip_name, length, frames, true,
		func(t: float, phase: float) -> void:
			_copy_pose(donor_skel, skel)
			_sway_pelvis(skel, sin(phase * TAU) * (0.018 if sprint else 0.014), 0.012 * cos(phase * TAU * 2.0))
			for foot in [["l", -1.0, 0.0], ["r", 1.0, 0.5]]:
				var u := fposmod(phase + float(foot[2]), 1.0)
				var rest_x: float = float(foot[1]) * wide
				var x := rest_x
				var y := rest_y
				if u < stance:
					x = rest_x + side * travel * (0.5 - u / stance)
				else:
					var v := (u - stance) / (1.0 - stance)
					x = rest_x + side * travel * (-0.5 + _smooth(v))
					y = rest_y + lift * sin(PI * v) * sin(PI * v)
				_ik_foot(skel, String(foot[0]), Vector3(x, y, -0.05 - 0.02 * float(foot[1]) * side))
			skel.force_update_all_bone_transforms()
	)

func _bake_backpedal(skel: Skeleton3D, anim: AnimationPlayer, donor_skel: Skeleton3D,
		donor_anim: AnimationPlayer, speed: float, length: float) -> Animation:
	var source := "run_backward" if donor_anim.has_animation("run_backward") else "walk_backward"
	var frames := 20
	var stance := 0.56
	var travel := speed * length * stance
	return _bake_cycle(skel, anim, donor_skel, donor_anim, source, "backpedal_run", length, frames, true,
		func(t: float, phase: float) -> void:
			_copy_pose(donor_skel, skel)
			_sway_pelvis(skel, 0.0, 0.010 * cos(phase * TAU * 2.0))
			for foot in [["l", -1.0, 0.0], ["r", 1.0, 0.5]]:
				var u := fposmod(phase + float(foot[2]), 1.0)
				var rest_x: float = float(foot[1]) * 0.15
				var z := -0.04
				var y := 0.075
				# Backpedal: planted foot travels forward in character space.
				if u < stance:
					z = -0.04 - travel * (0.5 - u / stance)
				else:
					var v := (u - stance) / (1.0 - stance)
					z = -0.04 - travel * (-0.5 + _smooth(v))
					y = 0.075 + 0.10 * sin(PI * v) * sin(PI * v)
				_ik_foot(skel, String(foot[0]), Vector3(rest_x, y, z))
			skel.force_update_all_bone_transforms()
	)

func _bake_turn(skel: Skeleton3D, anim: AnimationPlayer, side: float) -> Animation:
	var length := 0.50
	var frames := 16
	return _bake_cycle(skel, anim, skel, anim, "aim_idle", "turn_left" if side > 0.0 else "turn_right",
		length, frames, false,
		func(t: float, phase: float) -> void:
			anim.play("aim_idle", 0.0, 1.0)
			anim.seek(0.15, true)
			skel.force_update_all_bone_transforms()
			_sway_pelvis(skel, side * 0.012 * sin(phase * PI), 0.008 * sin(phase * PI))
			# Lead foot steps across, trail foot follows. Body stays facing
			# forward so gameplay can rotate the actor without a double turn.
			var lead := "l" if side > 0.0 else "r"
			var trail := "r" if side > 0.0 else "l"
			var lead_s := -1.0 if lead == "l" else 1.0
			var trail_s := -1.0 if trail == "l" else 1.0
			var lead_u := clampf(phase / 0.48, 0.0, 1.0)
			var trail_u := clampf((phase - 0.38) / 0.50, 0.0, 1.0)
			var lead_pos := Vector3(lead_s * 0.15, 0.075, -0.05)
			lead_pos.x += side * 0.20 * _smooth(lead_u)
			lead_pos.z += 0.08 * sin(lead_u * PI)
			lead_pos.y += 0.11 * sin(lead_u * PI) * sin(lead_u * PI)
			var trail_pos := Vector3(trail_s * 0.15, 0.075, -0.05)
			trail_pos.x += side * 0.13 * _smooth(trail_u)
			trail_pos.z -= 0.06 * sin(trail_u * PI)
			trail_pos.y += 0.10 * sin(trail_u * PI) * sin(trail_u * PI)
			if phase > 0.82:
				var settle := _smooth((phase - 0.82) / 0.18)
				lead_pos = lead_pos.lerp(Vector3(lead_s * 0.15, 0.075, -0.05), settle)
				trail_pos = trail_pos.lerp(Vector3(trail_s * 0.15, 0.075, -0.05), settle)
			_ik_foot(skel, lead, lead_pos)
			_ik_foot(skel, trail, trail_pos)
			skel.force_update_all_bone_transforms()
	)

func _bake_cycle(skel: Skeleton3D, anim: AnimationPlayer, donor_skel: Skeleton3D,
		donor_anim: AnimationPlayer, source: String, clip_name: String, length: float,
		frames: int, loop: bool, pose_fn: Callable) -> Animation:
	var clip := Animation.new()
	clip.length = length
	clip.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for i in skel.get_bone_count():
		var bone := skel.get_bone_name(i)
		var path := NodePath("Operator/Skeleton3D:%s" % bone)
		var rot := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rot, path)
		var pos := clip.add_track(Animation.TYPE_POSITION_3D)
		clip.track_set_path(pos, path)
		tracks[bone] = {"rot": rot, "pos": pos}
	if donor_anim.has_animation(source):
		donor_anim.play(source, 0.0, 1.0)
	for f in frames + 1:
		var phase := float(f) / float(frames)
		var t := phase * length
		if donor_anim.has_animation(source):
			var src_len := donor_anim.get_animation(source).length
			donor_anim.seek(fposmod(phase, 1.0) * src_len, true)
			donor_skel.force_update_all_bone_transforms()
		pose_fn.call(t, phase)
		for i in skel.get_bone_count():
			var bone := skel.get_bone_name(i)
			clip.rotation_track_insert_key(int(tracks[bone]["rot"]), t, skel.get_bone_pose_rotation(i))
			clip.position_track_insert_key(int(tracks[bone]["pos"]), t, skel.get_bone_pose_position(i))
	print("BAKED ", clip_name, " len=", length, " frames=", frames)
	return clip

func _copy_pose(src: Skeleton3D, dst: Skeleton3D) -> void:
	for i in dst.get_bone_count():
		var name := dst.get_bone_name(i)
		var j := src.find_bone(name)
		if j < 0:
			continue
		dst.set_bone_pose_rotation(i, src.get_bone_pose_rotation(j))
		dst.set_bone_pose_position(i, src.get_bone_pose_position(j))
	dst.force_update_all_bone_transforms()

func _sway_pelvis(skel: Skeleton3D, x: float, y: float) -> void:
	var pelvis := skel.find_bone("pelvis")
	if pelvis < 0:
		return
	var pose := skel.get_bone_pose_position(pelvis)
	skel.set_bone_pose_position(pelvis, pose + Vector3(x, y, 0.0))
	skel.force_update_all_bone_transforms()

func _ik_foot(skel: Skeleton3D, side: String, target: Vector3) -> void:
	var thigh := skel.find_bone("thigh_%s" % side)
	var calf := skel.find_bone("calf_%s" % side)
	var foot := skel.find_bone("foot_%s" % side)
	if thigh < 0 or calf < 0 or foot < 0:
		return
	var hip := skel.get_bone_global_pose(thigh).origin
	var knee_now := skel.get_bone_global_pose(calf).origin
	var foot_now := skel.get_bone_global_pose(foot).origin
	var thigh_len := hip.distance_to(knee_now)
	var calf_len := knee_now.distance_to(foot_now)
	var to_target := target - hip
	var dist := clampf(to_target.length(), 0.08, thigh_len + calf_len - 0.012)
	var dir := to_target / maxf(to_target.length(), 0.0001)
	var w := (dist * dist + thigh_len * thigh_len - calf_len * calf_len) / (2.0 * dist)
	var h := sqrt(maxf(0.0, thigh_len * thigh_len - w * w))
	var pole := hip + Vector3(signf(hip.x) * 0.08, -0.05, -0.35)
	var pole_dir := pole - hip
	pole_dir = pole_dir - dir * pole_dir.dot(dir)
	if pole_dir.length() < 0.001:
		pole_dir = Vector3(0, 0, -1)
	pole_dir = pole_dir.normalized()
	var knee := hip + dir * w + pole_dir * h
	_aim_bone(skel, thigh, calf, hip, knee)
	skel.force_update_all_bone_transforms()
	_aim_bone(skel, calf, foot, knee, target)
	skel.force_update_all_bone_transforms()
	var foot_pose := skel.get_bone_global_pose(foot)
	foot_pose.origin = target
	skel.set_bone_global_pose(foot, foot_pose)
	skel.force_update_all_bone_transforms()

func _aim_bone(skel: Skeleton3D, bone: int, child: int, from: Vector3, to: Vector3) -> void:
	var pose := skel.get_bone_global_pose(bone)
	var current := skel.get_bone_global_pose(child).origin - from
	var desired := to - from
	if current.length() < 0.0001 or desired.length() < 0.0001:
		return
	var rot := Quaternion(current.normalized(), desired.normalized())
	pose.basis = Basis(rot) * pose.basis
	pose.origin = from
	skel.set_bone_global_pose(bone, pose)

func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _load_motion() -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path(MOTION)
	if doc.append_from_file(path, state) != OK:
		return null
	return doc.generate_scene(state) as Node3D

func _skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var f := _skel(c)
		if f:
			return f
	return null

func _anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _anim(c)
		if f:
			return f
	return null
