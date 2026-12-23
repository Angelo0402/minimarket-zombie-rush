extends SceneTree
## Actual Title -> Multiplayer preview / Title -> Play, using profile selection.
## Run with isolated user://, never the player's own save.
const Chars := preload("res://characters/angelo/angelo_characters.gd")
const Session := preload("res://coop/coop_session.gd")
var issues: Array[String] = []
func _initialize(): run.call_deferred()
func check(ok: bool, reason: String):
	if not ok: issues.append(reason)
func run():
	create_timer(40.0).timeout.connect(func(): quit(2))
	var profile := ConfigFile.new()
	var scenario := "fresh"
	if OS.get_cmdline_user_args().size() > 0: scenario = OS.get_cmdline_user_args()[0]
	var expected := Chars.DEFAULT_ID
	if scenario != "fresh":
		var saved := "tactical"
		if scenario == "existing": saved = "operator_olive"; expected = saved
		if scenario == "invalid": saved = "not_a_character"
		profile.set_value("character", "id", saved)
		profile.set_value("other", "sentinel", 73)
		profile.save("user://wardrobe.cfg")
	else:
		check(not FileAccess.file_exists("user://wardrobe.cfg"), "fresh profile must be empty")
	check(Chars.selected_id() == expected and Chars.selected_id() == expected, "saved default/migration")
	if scenario != "fresh":
		var migrated := ConfigFile.new()
		migrated.load("user://wardrobe.cfg")
		check(migrated.get_value("character", "id") == expected and migrated.get_value("other", "sentinel") == 73, "migration preserve settings")
	check(Session.CHARACTERS == Chars.OPERATOR_IDS and not Session.valid_character("tactical"), "active roster")
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.multiplayer_button.pressed.emit()
	await scene_changed
	for i in 4: await process_frame
	var lobby = current_scene
	var body: Node3D = lobby.avatars[0].get_child(0)
	check(lobby.my_character == expected and body.get_meta("character_id") == expected and Chars.skeleton_of(body).get_bone_count() == 42, "lobby preview")
	check(body.scene_file_path == Chars.path_for(expected), "lobby imported GLB")
	lobby._back_to_title()
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 1000:
		if not g.intro_playing and is_instance_valid(g.player): break
		await process_frame
	for i in 4: await process_frame
	var avatar: Node3D = g.player.get_meta("angelo_character")
	check(g.player.get_meta("angelo_character_id") == expected and avatar.get_meta("character_id") == expected, "game character identity")
	check(avatar.scene_file_path == Chars.path_for(expected) and Chars.skeleton_of(avatar).get_bone_count() == 42, "game GLB/rig")
	check(is_instance_valid(g.operator_grip) and is_instance_valid(g.operator_grip.grip), "operator weapon grip")
	var stray := 0
	for n in g.player.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree() or avatar.is_ancestor_of(n): continue
		var p: Node = n
		var weapon := false
		while p != null and p != g.player:
			if p.has_meta("held_item"): weapon = true
			p = p.get_parent()
		if not weapon: stray += 1
	check(stray == 0, "duplicate visible body")
	print("OPERATOR_PRIMARY scenario=", scenario, " id=", expected, " scene=", avatar.scene_file_path, " stray=", stray, " issues=", issues)
	quit(0 if issues.is_empty() else 1)
