extends SceneTree
## Sesion/Red PRUEBA: rounder wardrobe volumes (photo direction) must not
## break the 4 characters x 5 presets contract: host-validated IDs only,
## 5 colors worn on whatever mesh type the builder uses, joint node names
## stable, lobby look persists into the match, wardrobe colors apply to
## round AND flat parts, Auto hides everything again.
const Presets := preload("res://coop/character_presets.gd")
const Session := preload("res://coop/coop_session.gd")
const Profile := preload("res://wardrobe/wardrobe_profile.gd")
const Fit := preload("res://wardrobe/wardrobe_fit.gd")
var fails: Array[String] = []

func check(n: String, c: bool) -> void:
	print("ROUND_PRESETS ", n, "=", c)
	if not c:
		fails.append(n)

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
	# --- 20 outfits: IDs host-valid, joints stable, 5 colors worn ---
	var outfits_ok := 0
	for ch in Presets.CHARACTERS:
		for i in 5:
			var s = Session.new()
			var joined: bool = s.join(1, ch, i) == ""
			var av: Node3D = Presets.build_avatar(ch, i)
			var joints_ok := true
			for path in ["Body", "Body/Head", "Body/ArmL/ForearmL/HandL",
					"Body/ArmR/ForearmR/HandR", "LegL/ShinL/FootL",
					"LegR/ShinR/FootR", "CharacterSkeleton"]:
				if av.get_node_or_null(path) == null:
					joints_ok = false
			var rig := av.get_node_or_null("CharacterSkeleton") as Skeleton3D
			for mount in ["Visual_Spine", "Visual_Head", "Visual_Arm_L",
					"Visual_Arm_R", "Visual_Leg_L", "Visual_Leg_R"]:
				if rig == null or rig.get_node_or_null(mount) == null:
					joints_ok = false
			var cols: Array = []
			_colors_under(av, cols)
			var d: Array = Presets.preset_data(ch, i)
			var worn := true
			for slot in range(1, 6):
				if not _has_color(cols, String(d[slot])):
					worn = false
			var meta_ok: bool = String(av.get_meta("character", "")) == ch \
					and int(av.get_meta("preset", -1)) == i
			if joined and joints_ok and worn and meta_ok \
					and rig != null and rig.get_bone_count() == 15:
				outfits_ok += 1
			else:
				print("ROUND_PRESETS outfit_bad ", ch, " ", i, " join=", joined,
						" joints=", joints_ok, " worn=", worn, " meta=", meta_ok)
			av.free()
	check("outfits_20of20_host_joints_colors", outfits_ok == 20)
	check("host_rejects_bad_ids", Session.new().join(1, "hero_z", 0) == "bad_character"
			and Session.new().join(1, "hero_a", 5) == "bad_preset"
			and Session.new().join(1, "hero_a", -1) == "bad_preset")

	# --- Persistence lobby -> match source: 20/20 round-trip, invalid refused ---
	var previous_look := Presets.load_look()
	var roundtrip := 0
	for ch in Presets.CHARACTERS:
		for i in 5:
			if Presets.save_look(ch, i) == OK:
				var back := Presets.load_look()
				if String(back.get("character", "")) == ch and int(back.get("preset", -1)) == i:
					roundtrip += 1
	check("persist_roundtrip_20of20", roundtrip == 20)
	Presets.save_look("hero_d", 4)
	check("persist_invalid_refused", Presets.save_look("hero_d", 5) != OK
			and Presets.save_look("hero_z", 0) != OK
			and String(Presets.load_look().get("character", "")) == "hero_d"
			and int(Presets.load_look().get("preset", -1)) == 4)

	# --- Wardrobe on a preset avatar: round volumes, flat details, colors ---
	var av2: Node3D = Presets.build_avatar("hero_a", 0)
	root.add_child(av2)
	await process_frame
	var fit: Node = Fit.install(av2, true)
	var state := Profile.defaults()
	state.manual = true
	# Every style index of every slot builds and shows; main slots have a
	# round (SphereMesh) part, glasses stay flat boxes only.
	var styles_ok := true
	for style in 3:
		for slot in Profile.SLOTS:
			state.styles[slot] = style
		fit.apply(state)
		for slot in Profile.SLOTS:
			var parts: Array = fit.pieces[slot]
			if slot == "head" and style == 2:
				continue # No Hat: no pieces by design
			if slot == "glasses" and style == 0:
				continue # None: no pieces by design
			if parts.is_empty():
				styles_ok = false
			var has_round := false
			for part in parts:
				if not part.visible:
					styles_ok = false
				if part.multimesh.mesh is SphereMesh:
					has_round = true
				if slot == "glasses" and not part.multimesh.mesh is SphereMesh: # thin ellipsoid, no slabs
					styles_ok = false
			if slot in ["top", "head", "pants", "shoes"] and not has_round:
				styles_ok = false
	check("wardrobe_all_styles_round_volumes_thin_glasses", styles_ok)
	# Color-only change recolors round AND flat parts (no rebuild path).
	for slot in Profile.SLOTS:
		state.styles[slot] = 0
	state.styles.glasses = 1
	fit.apply(state)
	var top_color := Color("#123456")
	state.colors.top = top_color
	fit.apply(state)
	var recolor_ok: bool = fit.pieces.top.size() >= 2
	for part in fit.pieces.top:
		var m := part.material_override as StandardMaterial3D
		if m == null or not m.albedo_color.is_equal_approx(top_color):
			recolor_ok = false
	check("wardrobe_recolor_round_and_flat", recolor_ok)
	# Round part is a unit sphere: instance scale = authored bbox, so the
	# ellipsoid occupies the same size/pos as the old box. (Headless dummy
	# renderer does not read MultiMesh instance transforms back.)
	# Part names survive style rebuilds (no @MultiMeshInstance3D@N renames).
	var torso_ok := false
	var names_ok := true
	for part in fit.pieces.top:
		if part.multimesh.mesh is SphereMesh:
			var aabb: AABB = part.multimesh.mesh.get_aabb()
			if absf(aabb.size.y - 1.0) < 0.01 and aabb.size.x > 0.95:
				torso_ok = true
		if not String(part.name).begins_with("Wardrobe_top_"):
			names_ok = false
	check("wardrobe_round_unit_sphere_same_bbox", torso_ok)
	check("wardrobe_part_names_stable_after_rebuild", names_ok)
	# Auto hides every wardrobe part again.
	state.manual = false
	fit.apply(state)
	var hidden_ok := true
	for slot in Profile.SLOTS:
		for part in fit.pieces[slot]:
			if part.visible:
				hidden_ok = false
	check("wardrobe_auto_hides_all", hidden_ok)
	av2.free()

	# --- Lobby look (hero_d preset 4) persists into the real match and
	# the match player's wardrobe builds round pieces on the same joints. ---
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	check("match_look_identity", String(g.player.get_meta("look_character", "")) == "hero_d"
			and int(g.player.get_meta("look_preset", -1)) == 4)
	var player_cols: Array = []
	_colors_under(g.player, player_cols)
	var md: Array = Presets.preset_data("hero_d", 4)
	var match_worn := true
	for slot in range(1, 6):
		if not _has_color(player_cols, String(md[slot])):
			match_worn = false
	check("match_wears_all_preset_colors", match_worn)
	var match_fit: Node = g.player.get_node("WardrobeFit")
	var mstate := Profile.defaults()
	mstate.manual = true
	match_fit.apply(mstate)
	var match_round := false
	for part in match_fit.pieces.top:
		if part.visible and part.multimesh.mesh is SphereMesh \
				and String(part.get_parent().name) == "Visual_Spine":
			match_round = true
	check("match_wardrobe_round_on_visual_spine", match_round)
	g.free()
	if previous_look.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Presets.LOOK_PATH))
	else:
		Presets.save_look(String(previous_look["character"]), int(previous_look["preset"]))
	print("ROUND_PRESETS RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
