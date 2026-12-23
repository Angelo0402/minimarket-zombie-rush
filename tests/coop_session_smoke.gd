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
	check("join_a", s.join(1, "operator_sand", 0) == "")
	check("dup_character", s.join(2, "operator_sand", 1) == "character_taken")
	check("bad_character", s.join(2, "hero_z", 0) == "bad_character")
	check("bad_preset", s.join(2, "operator_black", 5) == "bad_preset")
	check("join_b", s.join(2, "operator_black", 4) == "")
	# Wardrobe before Ready; locked while Ready; free again if un-Ready.
	check("look_change", s.set_look(2, "operator_gray", 2) == "")
	s.set_ready(2, true)
	check("look_locked_ready", s.set_look(2, "operator_black", 0) == "locked_ready")
	check("still_lobby_one_ready", s.phase == "lobby")
	# 2 players, all Ready -> early start, look preserved in snapshot.
	s.set_ready(1, true)
	check("early_start_2", s.phase == "loading" and s.start_reason == "all_ready")
	var snap: Dictionary = s.snapshot()
	check("look_preserved", String(snap["seats"][1]["character"]) == "operator_gray" and int(snap["seats"][1]["preset"]) == 2)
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
	t.join(1, "operator_sand", 0)
	t.join(2, "operator_black", 1)
	t.join(3, "operator_gray", 2)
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
	check("room_full", f.join(5, "operator_sand", 0) == "room_full")
	for i in 3:
		f.set_ready(i + 1, true)
	check("lobby_4_three_ready", f.phase == "lobby")
	f.set_ready(4, true)
	check("early_start_4", f.phase == "loading" and f.present_count() == 4)
	# Alone never launches on timeout.
	var solo = Session.new()
	solo.join(1, "operator_sand", 0)
	solo.set_ready(1, true)
	solo.tick(120.0)
	check("never_alone", solo.phase == "lobby")
	# Leave frees the character for someone else.
	var l = Session.new()
	l.join(1, "operator_sand", 0)
	l.join(2, "operator_black", 0)
	l.leave(2)
	check("leave_frees_character", l.join(3, "operator_black", 3) == "")
	# Dropout during loading: 3 seated, unloaded leaves, rest prep.
	var dr = Session.new()
	dr.join(1,"operator_sand",0); dr.join(2,"operator_black",1); dr.join(3,"operator_gray",2)
	dr.set_ready(1,true); dr.set_ready(2,true); dr.set_ready(3,true)
	dr.mark_loaded(1); dr.mark_loaded(2)
	dr.leave(3)
	check("dropout_loading_prep", dr.phase=="prep" and dr.present_count()==2)
	# Dropout leaving 1 during loading: abort, never alone.
	var dr2 = Session.new()
	dr2.join(1,"operator_sand",0); dr2.join(2,"operator_black",1)
	dr2.set_ready(1,true); dr2.set_ready(2,true)
	dr2.mark_loaded(1); dr2.leave(2)
	check("dropout_loading_abort", dr2.phase=="aborted" and dr2.abort_reason=="not_enough_players")
	# Host left during loading: clean abort.
	var hl = Session.new()
	hl.join(1,"operator_sand",0); hl.join(2,"operator_black",1)
	hl.set_ready(1,true); hl.set_ready(2,true); hl.host_left()
	check("host_left_abort", hl.phase=="aborted" and hl.abort_reason=="host_left")
	# Loading timeout: unloaded dropped, >=2 loaded prep; else abort.
	var lt = Session.new()
	lt.join(1,"operator_sand",0); lt.join(2,"operator_black",1); lt.join(3,"operator_gray",2)
	lt.set_ready(1,true); lt.set_ready(2,true); lt.set_ready(3,true)
	lt.mark_loaded(1); lt.mark_loaded(2); lt.tick(31.0)
	check("loading_timeout_prep", lt.phase=="prep" and lt.present_count()==2)
	var lt2 = Session.new()
	lt2.join(1,"operator_sand",0); lt2.join(2,"operator_black",1)
	lt2.set_ready(1,true); lt2.set_ready(2,true)
	lt2.mark_loaded(1); lt2.tick(31.0)
	check("loading_timeout_abort", lt2.phase=="aborted" and lt2.abort_reason=="loading_timeout")
	# LAN discovery packets: valid find/host, junk and unjoinable rejected.
	check("discovery_find", String(Session.parse_discovery(Session.discovery_request()).get("kind", "")) == "find")
	var reply: Dictionary = Session.parse_discovery(Session.discovery_reply(24567, 1, "lobby"))
	check("discovery_host", String(reply.get("kind", "")) == "host" and int(reply["port"]) == 24567 and int(reply["seats"]) == 1)
	check("discovery_junk", Session.parse_discovery("hello".to_utf8_buffer()).is_empty())
	check("discovery_full", Session.parse_discovery(Session.discovery_reply(24567, 4, "lobby")).is_empty())
	check("discovery_started", Session.parse_discovery(Session.discovery_reply(24567, 2, "loading")).is_empty())
	check("discovery_bad_port", Session.parse_discovery(Session.discovery_reply(80, 1, "lobby")).is_empty())
	print("COOP SMOKE fails=", fails)
	quit(0 if fails.is_empty() else 1)
