extends SceneTree
## Archived Angelo 5 characters: every GLB loads, skeleton has exactly 36 bones,
## all 8 animations exist, same spawn path serves lobby and match.
const Chars := preload("res://characters/angelo/angelo_characters.gd")

func _init() -> void:
	var failures := 0
	for id in Chars.IDS:
		var root := Chars.spawn(id)
		if root == null:
			push_error("FAIL spawn " + id)
			failures += 1
			continue
		get_root().add_child(root)
		var skel := Chars.skeleton_of(root)
		var bones := skel.get_bone_count() if skel != null else -1
		if bones != Chars.BONE_COUNT:
			push_error("FAIL %s bones=%d want 36" % [id, bones])
			failures += 1
		for a in Chars.ANIMS:
			if not Chars.play(root, a, 0.0):
				push_error("FAIL %s missing anim %s" % [id, a])
				failures += 1
		var want := Chars.drive(root, 4.0, false, false, false, false, false)
		if want != "run":
			push_error("FAIL %s drive=%s want run" % [id, want])
			failures += 1
		print("ANGELO_CHAR %s bones=%d anims=8" % [id, bones])
		root.queue_free()
	if Chars.select("operator_olive") != "operator_olive" or Chars.selected_id() != "operator_olive":
		push_error("FAIL selection persistence")
		failures += 1
	Chars.select("operator_sand")
	print("ANGELO_CHARACTERS_SMOKE ", "PASS" if failures == 0 else "FAIL %d" % failures)
	quit(0 if failures == 0 else 1)
