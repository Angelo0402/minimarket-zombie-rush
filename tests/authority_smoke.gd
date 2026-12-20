extends SceneTree
## Authority PRUEBA: same board/door never paid twice, requests
## bound player+match, no private balances in shared state.
const Authority := preload("res://coop/authority.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("AUTH ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	var a = Authority.new("match-1")
	# Two players race the same board revision: only first +$10.
	var b1: Dictionary = a.commit_board(1, "board:win_a:3", "req-b1")
	var b2: Dictionary = a.commit_board(2, "board:win_a:3", "req-b2")
	check("board_once", b1.ok and not b2.ok and a.wallet(1) == 10 and a.wallet(2) == 0)
	check("board_replay_same_peer", a.commit_board(1, "board:win_a:3", "req-b1").ok and a.wallet(1) == 10)
	check("request_steal_rejected", not a.commit_board(2, "board:win_a:4", "req-b1").ok and a.wallet(2) == 0)
	# Door: payer only, second payer never charged.
	a.earn(1, 600, "kill:1")
	a.earn(2, 600, "kill:2")
	var d1: Dictionary = a.buy_door(1, "door:gate_a", 500, "req-d1", true)
	var d2: Dictionary = a.buy_door(2, "door:gate_a", 500, "req-d2", true)
	check("door_payer_once", d1.ok and not d2.ok and a.wallet(1) == 110 and a.wallet(2) == 600)
	check("door_replay_no_double", a.buy_door(1, "door:gate_a", 500, "req-d1", true).ok and a.wallet(1) == 110)
	check("earn_once", not a.earn(1, 600, "kill:1").ok and a.wallet(1) == 110)
	# Privacy: shared snapshot has no balances; private is own only.
	var pub := JSON.stringify(a.public_snapshot())
	check("public_no_balances", not pub.contains("110") and not pub.contains("600") and not pub.contains("wallet"))
	var priv: Dictionary = a.private_snapshot(2)
	check("private_own_only", priv.balance == 600 and priv.peer == 2)
	# Other match is a clean authority: same claim key free there.
	var other = Authority.new("match-2")
	check("match_isolated", other.commit_board(2, "board:win_a:3", "req-b1").ok and other.wallet(2) == 10)
	print("AUTH RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
