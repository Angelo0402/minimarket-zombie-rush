extends SceneTree
## Angelo 2026-12-20 PRUEBA: 5 presets/character, skeleton pose, door entry.
const Presets := preload("res://coop/character_presets.gd")
const Session := preload("res://coop/coop_session.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("LOBBY ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	for ch in Presets.CHARACTERS:
		check("presets5_" + ch, Presets.PRESETS[ch].size() == 5)
		var seen := {}
		for i in 5:
			var d: Array = Presets.preset_data(ch, i)
			seen[d[1] + d[2] + d[3]] = true
			check("valid_%s_%d" % [ch, i], Presets.valid(ch, i) and Session.valid_preset(i))
		check("distinct_" + ch, seen.size() == 5)
	check("bad_preset_rejected", not Presets.valid("hero_a", 5))
	var av: Node3D = Presets.build_avatar("hero_b", 3)
	root.add_child(av)
	await process_frame
	await process_frame
	var rig: Skeleton3D = av.get_node("CharacterSkeleton")
	check("skeleton_15_bones", rig.get_bone_count() == 15)
	check("avatar_pequeno", is_equal_approx(av.scale.x, Presets.AVATAR_SCALE) and av.scale.x <= 0.80)
	var arm_before: float = av.get_node("Body/ArmL").rotation.x
	Presets.pose(av, 1.25, false)
	check("pose_moves_arm", absf(av.get_node("Body/ArmL").rotation.x - arm_before) > 0.001)
	# Pose -> anim: hands and feet move over time, not a statue.
	var hand_a: float = av.get_node("Body/ArmL/ForearmL/HandL").rotation.z
	Presets.pose(av, 1.85, false)
	check("pose_animates_hand", absf(av.get_node("Body/ArmL/ForearmL/HandL").rotation.z - hand_a) > 0.01)
	var foot_min := 999.0
	var foot_max := -999.0
	for i in range(60):
		Presets.pose(av, float(i) * 0.05, false)
		var fx: float = av.get_node("LegL/ShinL/FootL").rotation.x
		foot_min = minf(foot_min, fx)
		foot_max = maxf(foot_max, fx)
	check("pose_animates_foot", foot_max - foot_min > 0.03)
	Presets.pose(av, 1.25, true)
	check("ready_arms_up", av.get_node("Body/ArmL").rotation.z < -2.0)
	check("ready_knees_bend", av.get_node("LegL/ShinL").rotation.x > 0.15 and av.get_node("LegR/ShinR").rotation.x > 0.15)
	check("ready_ankles_counter", av.get_node("LegL/ShinL/FootL").rotation.x < -0.1)
	# Real game: openers spawn at entries and walk through, never pop inside.
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	check("player_pequeno_same_as_lobby", is_equal_approx(g.player.scale.x, Presets.AVATAR_SCALE) and g.player.scale.x <= 0.80)
	check("player_skeleton_15", g.player.get_node("CharacterSkeleton").get_bone_count() == 15)
	var entering := 0
	for a in g.wave_actors:
		if a.has_meta("entering_through"):
			entering += 1
			var from: Vector3 = a.get_meta("entering_from")
			var ok := false
			for e in g.ENTRY_POINTS:
				if from.distance_to(e[0]) < 0.01: ok = true
			check("spawn_at_entry", ok)
	check("openers_entering", entering > 0)
	print("LOBBY RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
