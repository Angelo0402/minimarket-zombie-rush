extends SceneTree
## Paid door + squad spawn + feedback privacy PRUEBA.
const PaidDoor := preload("res://coop/paid_door.gd")
const CoopMap := preload("res://coop/coop_map.gd")
const Feedback := preload("res://coop/feedback_button.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("DOOR ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	var d = PaidDoor.new()
	root.add_child(d)
	check("start_zero", d.wallet(1) == 0 and d.wallet(2) == 0)
	check("insufficient", not d.buy(1, "gate_a", "r1", true).ok and not d.is_open("gate_a"))
	d.earn(1, 600, "kill:1")
	check("earn_once", not d.earn(1, 600, "kill:1").ok and d.wallet(1) == 600)
	check("out_of_range", not d.buy(1, "gate_a", "r2", false).ok and d.wallet(1) == 600)
	d.on_round_advanced(5)
	check("round_no_auto_open", not d.is_open("gate_a"))
	var r: Dictionary = d.buy(1, "gate_a", "r3", true)
	check("buy_payer_only", r.ok and d.wallet(1) == 100 and d.wallet(2) == 0 and d.is_open("gate_a"))
	var replay: Dictionary = d.buy(1, "gate_a", "r3", true)
	check("replay_no_double", replay.ok and d.wallet(1) == 100)
	d.earn(2, 900, "kill:2")
	check("already_open_no_charge", not d.buy(2, "gate_a", "r4", true).ok and d.wallet(2) == 900)
	# Public snapshot: door state only, balances never broadcast.
	check("public_no_wallets", not JSON.stringify(d.snapshot()).contains("wallet"))
	# Host snapshot: door open + wallets travel (host persistence).
	var late = PaidDoor.new()
	root.add_child(late)
	late.apply_snapshot(JSON.parse_string(JSON.stringify(d.host_snapshot())))
	check("late_join_state", late.is_open("gate_a") and late.wallet(1) == 100 and late.wallet(2) == 900)
	# Squad spawn: 4 distinct offsets, shared staging.
	var seen := {}
	for i in 4:
		seen[str(CoopMap.spawn_position(i))] = true
	check("spawn_4_distinct", seen.size() == 4)
	# Feedback: clean URL, no text/telemetry query.
	var f = Feedback.new()
	check("feedback_url_clean", f.github_issue_url() == "https://github.com/Angelo0402/minimarket-zombie-rush/issues/new")
	print("DOOR RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
