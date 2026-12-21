extends SceneTree
## HUD polish guard: one ROUND pill (no banner duplicate), compact START,
## outlined bottom hint. Real partida scene, no fixture.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	var fails: Array[String] = []
	# Wave 1 has no special cue: banner must not repeat the ROUND pill.
	if g.banner.visible and g.banner.text.begins_with("ROUND"):
		fails.append("banner_duplicates_round_pill:" + g.banner.text)
	var start: Rect2 = g.pause_panel.start_button.get_global_rect()
	if start.size.x > 96.0 or start.size.y > 46.0:
		fails.append("start_not_compact:" + str(start.size))
	if g.pause_panel.start_button.text != "START":
		fails.append("start_text")
	if g.hint.get_theme_constant("outline_size") < 5:
		fails.append("hint_no_outline")
	# Special cue still announces (wave 2 runners), without ROUND prefix.
	g.wave = 2
	g.start_wave()
	if not g.banner.visible or g.banner.text != "RUNNERS":
		fails.append("special_cue_banner:" + g.banner.text)
	print("HUD NO-DUP ", "PASS" if fails.is_empty() else "FAIL " + str(fails),
		" start=", start, " banner='", g.banner.text, "' hint='", g.hint.text, "'")
	quit(0 if fails.is_empty() else 1)
