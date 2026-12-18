extends RefCounted
## Co-op authority (PRUEBA, Angelo/Dot 2026-12-18): one host owns
## money + claims. Every request is bound to player + match + action;
## a request_id replayed by another player is rejected, replayed by
## the same player returns the stored receipt (no double pay/charge).
## Two players can never collect the same board or pay the same door:
## claim keys (board revision / door id) are won once, host-side.
## Private balances NEVER enter shared state: public_snapshot has no
## wallets; private_snapshot(peer) carries only that peer's balance.
var match_id := ""
var wallets := {} # peer -> int, host-private
var receipts := {} # "peer:action:request" -> Dictionary
var request_owners := {} # request_id -> peer (anti-steal)
var claims := {} # claim_key -> peer (board/door won once)
var earned_keys := {}

func _init(p_match_id: String = "match") -> void:
	match_id = p_match_id

func wallet(peer: int) -> int:
	return int(wallets.get(peer, 0))

func _bind(peer: int, action: String, request_id: String) -> String:
	# Returns receipt key, or "" if request belongs to another peer.
	if request_id == "" or peer <= 0:
		return ""
	if request_owners.has(request_id) and int(request_owners[request_id]) != peer:
		return ""
	request_owners[request_id] = peer
	return "%d:%s:%s:%s" % [peer, match_id, action, request_id]

func earn(peer: int, amount: int, key: String) -> Dictionary:
	if peer <= 0 or amount <= 0:
		return {"ok": false, "reason": "bad_earn"}
	var k := "%s:%s" % [match_id, key]
	if earned_keys.has(k):
		return {"ok": false, "reason": "already_earned", "balance": wallet(peer)}
	earned_keys[k] = true
	wallets[peer] = wallet(peer) + amount
	return {"ok": true, "peer": peer, "amount": amount, "balance": wallet(peer)}

## Board repair: claim_key = "board:<window>:<revision>".
## First committer wins +$10; second player gets nothing.
func commit_board(peer: int, claim_key: String, request_id: String, pay := 10) -> Dictionary:
	var rk := _bind(peer, "board", request_id)
	if rk == "":
		return {"ok": false, "reason": "request_not_yours"}
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	var r: Dictionary
	if claims.has(claim_key):
		r = {"ok": false, "reason": "already_claimed", "peer": peer, "balance": wallet(peer)}
	else:
		claims[claim_key] = peer
		wallets[peer] = wallet(peer) + pay
		r = {"ok": true, "peer": peer, "pay": pay, "balance": wallet(peer)}
	receipts[rk] = r.duplicate()
	return r

## Paid door: claim_key = "door:<id>". Only payer debited, once.
## Second payer / replay never charged again.
func buy_door(peer: int, claim_key: String, price: int, request_id: String, in_range: bool) -> Dictionary:
	var rk := _bind(peer, "door", request_id)
	if rk == "":
		return {"ok": false, "reason": "request_not_yours"}
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	var r: Dictionary
	if claims.has(claim_key):
		r = {"ok": false, "reason": "already_open", "peer": peer, "balance": wallet(peer)}
	elif not in_range:
		r = {"ok": false, "reason": "out_of_range", "peer": peer, "balance": wallet(peer)}
	elif wallet(peer) < price:
		r = {"ok": false, "reason": "insufficient", "peer": peer, "balance": wallet(peer)}
	else:
		claims[claim_key] = peer
		wallets[peer] = wallet(peer) - price
		r = {"ok": true, "peer": peer, "price": price, "balance": wallet(peer)}
	receipts[rk] = r.duplicate()
	return r

func is_claimed(claim_key: String) -> bool:
	return claims.has(claim_key)

## Shared state for everyone: claims only, NO private balances.
func public_snapshot() -> Dictionary:
	return {"match_id": match_id, "claims": claims.duplicate(true)}

## Per-peer state: only their own balance, nobody else's.
func private_snapshot(peer: int) -> Dictionary:
	return {"match_id": match_id, "peer": peer, "balance": wallet(peer)}
