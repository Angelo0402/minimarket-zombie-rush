extends SceneTree
const Mastery = preload("res://arcade_weapon_xp.gd")
var errors := 0

func check(condition: bool, reason: String) -> void:
	if not condition:
		errors += 1
		printerr(reason)

func _initialize() -> void:
	var xp = Mastery.new()
	check(xp.status("pistol") == {"level":1,"xp":0,"needed":3,"maxed":false}, "new run")
	check(not xp.credit_kill("grenade", 1) and not xp.credit_kill("pistol", 0), "unsupported source or invalid life")
	check(xp.credit_kill("handgun", 1) and not xp.credit_kill("rifle", 1), "once per life across weapons")
	check(xp.credit_kill(" pistol ", 4) and xp.credit_kill("PISTOL", 2), "delayed out-of-order kill")
	check(xp.status("pistol").level == 2 and xp.status("pistol").xp == 0, "third kill rolls HUD")
	check(xp.status("rifle").xp == 0 and xp.credit_kill("assault rifle", 3) and xp.status("rifle").xp == 1, "independent progress")
	for i in range(5, 100):
		xp.credit_kill("flamethrower", i)
	check(xp.status("flame") == {"level":6,"xp":0,"needed":0,"maxed":true}, "cap")
	var snapshot: Dictionary = xp.status("pistol")
	snapshot.level = -5
	check(xp.status("pistol").level == 2, "HUD cannot mutate progression")
	xp.reset_run()
	check(xp.status("pistol").level == 1 and xp.credit_kill("pistol", 1), "retry clears rank and duplicate tracking")
	if errors == 0: print("PASS: weapon mastery source identity, validation, dedup, tier changes, reset")
	quit(errors)
