extends SceneTree
## Bloque8 Sesion fase 2: solo money IS the coop Authority wallet
## (peer 1). No second pocket: legacy `money` reads/writes delegate,
## gameplay earn/spend goes through catalog + claims.
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("SOLO_WALLET ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	await process_frame
	# One pocket, both directions.
	g.money = 95
	check("setter_is_authority", g.wallet_auth.wallet(1) == 95 and g.money == 95)
	g.wallet_auth.restore_wallet(1, 40)
	check("getter_is_authority", g.money == 40)
	g.money = -50
	check("restore_clamped", g.money == 0)
	# Earn: once-only key, bad amounts rejected, no negative pocket.
	check("earn_ok", g.earn_money(100, "kill:t1") and g.money == 100)
	check("earn_once", not g.earn_money(100, "kill:t1") and g.money == 100)
	check("earn_bad_rejected", not g.earn_money(0) and not g.earn_money(-5) \
		and not g.earn_money(999999) and g.money == 100)
	# Spend: catalog price, insufficient = no debit, claim = once.
	check("spend_insufficient", not g.spend_money("crate", 400) and g.money == 100)
	check("spend_ok", g.spend_money("crate", 40) and g.money == 60)
	check("spend_repeatable_no_claim", g.spend_money("trap", 30) and g.money == 30)
	g.earn_money(100, "kill:t2")
	check("claim_once", g.spend_money("perk:vital", 50, "perk:vital") \
		and g.money == 80 \
		and not g.spend_money("perk:vital", 50, "perk:vital") \
		and g.money == 80)
	# Real path: buy_upgrade debits the same wallet, repeat free.
	g.money = 30
	check("buy_upgrade_debits", g.buy_upgrade("smg") and g.money == 0 \
		and g.wallet_auth.wallet(1) == 0)
	g.money = 30
	check("buy_upgrade_repeat_no_charge", not g.buy_upgrade("smg") and g.money == 30)
	# Checkpoint roundtrip carries the authority balance.
	g.save_checkpoint(false)
	g.money = 0
	g.restore_run_checkpoint()
	check("checkpoint_roundtrip", g.money == 30 and g.wallet_auth.wallet(1) == 30)
	# Privacy: public snapshot has no balances, private only own.
	var pub: Dictionary = g.wallet_auth.public_snapshot()
	var priv: Dictionary = g.wallet_auth.private_snapshot(1)
	check("snapshot_privacy", not pub.has("wallets") and int(priv.balance) == 30)
	print("SOLO_WALLET_RESULT ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
	quit(0 if fails.is_empty() else 1)
