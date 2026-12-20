extends SceneTree
## Bloque7 Sesion: ONE wallet authority. Door/grenades/barricade
## share one pocket; client price/pay never read; receipts bind
## peer+action; public snapshots carry no balances.
const Authority := preload("res://coop/authority.gd")
const PaidDoor := preload("res://coop/paid_door.gd")
const Grenades := preload("res://coop/grenades.gd")
const Barricade := preload("res://coop/window_barricade.gd")
const CoopMap := preload("res://coop/coop_map.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("WALLET ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var a = Authority.new("match-b7")
	var door = PaidDoor.new(); root.add_child(door); door.bind_authority(a)
	var gren = Grenades.new(); root.add_child(gren); gren.bind_authority(a)
	var barr = Barricade.new(); root.add_child(barr); barr.bind_authority(a)
	barr.window_id = "win_a"
	check("same_instance", door.authority == a and gren.authority == a and barr.authority == a)
	# Board +$10 lands in the shared pocket, spendable everywhere.
	barr.tear_board()
	check("board_pay_shared", barr.try_acquire(1) and barr.commit(1).ok \
		and a.wallet(1) == 10 and door.wallet(1) == 10 and gren.wallet(1) == 10)
	# Same earn key reported by two systems pays once total.
	door.earn(1, 600, "kill:1")
	check("earn_once_across_systems", not gren.earn(1, 600, "kill:1").ok \
		and a.wallet(1) == 610)
	# Grenade extra + door debit the same pocket, payer only.
	gren.grant_round(1, [1, 2])
	check("grenade_debits_shared", gren.buy_extra(1, "g1", true).ok \
		and a.wallet(1) == 360 and a.wallet(2) == 0)
	door.earn(1, 200, "kill:2")
	check("door_debits_shared", door.buy(1, "gate_a", "d1", true).ok \
		and a.wallet(1) == 60 and door.is_open("gate_a"))
	# Replay same peer: receipt, no double debit. Other peer: rejected,
	# no receipt/balance leak.
	check("replay_no_double", door.buy(1, "gate_a", "d1", true).ok and a.wallet(1) == 60)
	var steal: Dictionary = gren.buy_extra(2, "d1", true)
	check("request_steal_rejected", not steal.ok \
		and steal.get("reason", "") == "request_not_yours" and a.wallet(2) == 0)
	# Client-set pay/price ignored: board always +10, catalog price wins.
	check("board_pay_fixed", a.commit_board(2, "board:win_b:0", "b9", 999999).ok \
		and a.wallet(2) == 10)
	a.register_price("door:gate_b", 500)
	a.earn(2, 600, "kill:3")
	var cheap: Dictionary = a.buy_door(2, "door:gate_b", 1, "d9", true)
	check("catalog_price_wins", cheap.ok and int(cheap["price"]) == 500 \
		and a.wallet(2) == 110)
	# Fail closed: unknown spend action, bad earn amounts/keys/peers.
	check("spend_no_price_closed", not a.spend(1, "free_stuff", "s1").ok \
		and a.wallet(1) == 60)
	check("earn_caps", not a.earn(1, 999999, "kill:big").ok \
		and not a.earn(1, 50, "").ok and not a.earn(0, 50, "kill:0").ok \
		and a.wallet(1) == 60)
	# Cross-action id reuse by same peer is not a free receipt:
	# earn key "x1" must not replay as a grenade buy.
	gren.earn(1, 300, "x1")
	var cross: Dictionary = gren.buy_extra(1, "x1", true)
	check("cross_action_no_free_buy", cross.ok and a.wallet(1) == 110 \
		and gren.count(1) == 4)
	# Throw receipt steal rejected.
	check("throw_steal_rejected", gren.throw_grenade(1, "t1").ok \
		and not gren.throw_grenade(2, "t1").ok and gren.count(2) == 2)
	# Privacy: every public snapshot balance-free; private own only.
	var pub := JSON.stringify(a.public_snapshot()) \
		+ JSON.stringify(door.snapshot()) + JSON.stringify(gren.snapshot())
	check("public_no_balances", not pub.contains("wallet") \
		and not pub.contains("balance"))
	check("private_own_only", a.private_snapshot(1)["balance"] == 110 \
		and a.private_snapshot(2)["peer"] == 2)
	# Denied spend retry with same request_id after earning is legal.
	var a2 = Authority.new("match-b7b")
	a2.register_price("grenade_extra", 250)
	check("denied_retry_legal", not a2.spend(1, "grenade_extra", "r1").ok \
		and a2.earn(1, 300, "kill:r").ok \
		and a2.spend(1, "grenade_extra", "r1").ok and a2.wallet(1) == 50)
	# Real map wiring: one authority instance for door + grenades.
	var map = CoopMap.new()
	root.add_child(map)
	await process_frame
	await process_frame
	check("coop_map_one_wallet", map.authority != null \
		and map.paid_door.authority == map.authority \
		and map.grenades.authority == map.authority)
	print("WALLET RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
