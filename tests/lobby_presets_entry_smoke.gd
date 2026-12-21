extends SceneTree
## Angelo 2026-12-20 PRUEBA: 5 presets/character, skeleton pose, door entry.
const Presets := preload("res://coop/character_presets.gd")
const Session := preload("res://coop/coop_session.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("LOBBY ", n, "=", c)
	if not c: fails.append(n)
func _colors_under(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var m := (node as MeshInstance3D).material_override as StandardMaterial3D
		if m != null:
			out.append(m.albedo_color)
	for child in node.get_children():
		_colors_under(child, out)
func _has_color(colors: Array, hex: String) -> bool:
	for c in colors:
		if (c as Color).is_equal_approx(Color(hex)):
			return true
	return false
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
	# Persistence: all 4 characters x 5 presets round-trip through
	# user://coop_look.cfg, and every avatar actually wears its 5 colors
	# (shirt/pants/shoes/hair/skin). Previous look restored at the end.
	var previous_look := Presets.load_look()
	var roundtrip := 0
	var wearing := 0
	for ch in Presets.CHARACTERS:
		for i in 5:
			if Presets.save_look(ch, i) == OK:
				var back := Presets.load_look()
				if String(back.get("character", "")) == ch and int(back.get("preset", -1)) == i:
					roundtrip += 1
			var look_av: Node3D = Presets.build_avatar(ch, i)
			var cols: Array = []
			_colors_under(look_av, cols)
			var d: Array = Presets.preset_data(ch, i)
			var all_worn := true
			for slot in range(1, 6):
				if not _has_color(cols, String(d[slot])):
					all_worn = false
			if all_worn:
				wearing += 1
			look_av.free()
	check("persist_roundtrip_20of20", roundtrip == 20)
	check("avatar_wears_all_colors_20of20", wearing == 20)
	# Invalid IDs are refused and never overwrite the saved look.
	Presets.save_look("hero_c", 3)
	check("persist_bad_preset_refused", Presets.save_look("hero_c", 5) != OK and int(Presets.load_look().get("preset", -1)) == 3)
	check("persist_bad_character_refused", Presets.save_look("hero_z", 0) != OK and String(Presets.load_look().get("character", "")) == "hero_c")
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
	# Saved lobby look (hero_c preset 3) persists into the real match:
	# identity meta + all 5 preset colors on the player body.
	check("match_look_identity", String(g.player.get_meta("look_character", "")) == "hero_c" and int(g.player.get_meta("look_preset", -1)) == 3)
	var player_cols: Array = []
	_colors_under(g.player, player_cols)
	var match_data: Array = Presets.preset_data("hero_c", 3)
	var match_worn := true
	for slot in range(1, 6):
		if not _has_color(player_cols, String(match_data[slot])):
			match_worn = false
			print("LOBBY match_missing_color slot=", slot, " hex=", match_data[slot])
	check("match_wears_all_preset_colors", match_worn)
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
	if previous_look.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Presets.LOOK_PATH))
	else:
		Presets.save_look(String(previous_look["character"]), int(previous_look["preset"]))
	print("LOBBY RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
