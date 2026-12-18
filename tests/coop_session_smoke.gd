extends SceneTree
## Co-op session rules smoke (PRUEBA): 2/3/4 seats, unique characters,
## preset validation, wardrobe lock, Ready early start, 60s lobby timeout,
## never alone, loading gate, 60s prep after all loaded, look preserved.
const Session := preload("res://coop/coop_session.gd")
var fails: Array[String] = []

func check(name: String, cond: bool) -> void:
	print("COOP ", name, "=", cond)
	if not cond:
		fails.append(name)

func _initialize() -> void:
	# Defaults are the real rules.
	var d = Session.new()
	check("defaults_60_60", d.lobby_seconds == 60.0 and d.prep_seconds == 60.0)
	# Validation + uniqueness + room full.
	var s = Session.new()
	check("join_a", s.join(1, "hero_a", 0) == "")
	check("dup_character", s.join(2, "hero_a", 1) == "character_taken")
	check("bad_character", s.join(2, "hero_z", 0) == "bad_character")
	check("bad_preset", s.join(2, "hero_b", 5) == "bad_preset")
	check("join_b", s.join(2, "hero_b", 4) == "")
	# Wardrobe before Ready; locked while Ready; free again if un-Ready.
	check("look_change", s.set_look(2, "hero_c", 2) == "")
	s.set_ready(2, true)
	check("look_locked_ready", s.set_look(2, "hero_b", 0) == "locked_ready")
	check("still_lobby_one_ready", s.phase == "lobby")
	# 2 players, all Ready -> early start, look preserved in snapshot.
	s.set_ready(1, true)
	check("early_start_2", s.phase == "loading" and s.start_reason == "all_ready")
	var snap: Dictionary = s.snapshot()
	check("look_preserved", String(snap["seats"][1]["character"]) == "hero_c" and int(snap["seats"][1]["preset"]) == 2)
	# Prep starts only after ALL loaded.
	s.mark_loaded(1)
	check("prep_waits_all_loaded", s.phase == "loading")
	s.mark_loaded(2)
	check("prep_after_loaded", s.phase == "prep" and s.prep_left == 60.0)
	s.tick(59.0)
	check("prep_running", s.phase == "prep")
	s.tick(1.0)
	check("prep_done_in_match", s.phase == "in_match")
	# 3 players, one not Ready, lobby 60s expiry starts with all present.
	var t = Session.new()
	t.join(1, "hero_a", 0)
	t.join(2, "hero_b", 1)
	t.join(3, "hero_c", 2)
	t.set_ready(1, true)
	t.set_ready(2, true)
	t.tick(59.0)
	check("lobby_3_still_waiting", t.phase == "lobby")
	t.tick(1.0)
	check("timeout_start_3", t.phase == "loading" and t.start_reason == "lobby_timeout" and t.present_count() == 3)
	# 4 players fill the room; 5th rejected; all Ready starts early.
	var f = Session.new()
	for i in 4:
		check("join_%d" % (i + 1), f.join(i + 1, Session.CHARACTERS[i], i) == "")
	check("room_full", f.join(5, "hero_a", 0) == "room_full")
	for i in 3:
		f.set_ready(i + 1, true)
	check("lobby_4_three_ready", f.phase == "lobby")
	f.set_ready(4, true)
	check("early_start_4", f.phase == "loading" and f.present_count() == 4)
	# Alone never launches on timeout.
	var solo = Session.new()
	solo.join(1, "hero_a", 0)
	solo.set_ready(1, true)
	solo.tick(120.0)
	check("never_alone", solo.phase == "lobby")
	# Leave frees the character for someone else.
	var l = Session.new()
	l.join(1, "hero_a", 0)
	l.join(2, "hero_b", 0)
	l.leave(2)
	check("leave_frees_character", l.join(3, "hero_b", 3) == "")
	print("COOP SMOKE fails=", fails)
	quit(0 if fails.is_empty() else 1)
