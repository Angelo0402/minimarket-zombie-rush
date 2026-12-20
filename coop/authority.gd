extends RefCounted
## SINGLE wallet authority (PRUEBA bloque7 Sesion, 2026-12-20).
## One host instance owns ALL co-op money: paid_door, grenades and
## window_barricade delegate here (bind_authority); none of them keeps
## its own wallets dict anymore. Solo main.gd `money` is phase 2
## (see HANDOFF bloque7: exact call sites, gameplay seat owns main).
##
## Security contract (host = only trusted side):
## - Clients send INTENTS only: (action, request_id). Peer id comes
##   from the authenticated session, never from the payload.
## - Prices/pay come from the host catalog (register_price /
##   register_earn) or fixed consts. A client-supplied price, pay or
##   balance is never read: buy_door/commit_board keep legacy params
##   for call-site compat but IGNORE them when a catalog price exists
##   (board pay is always BOARD_PAY).
## - earn() is HOST-INTERNAL (kill/board events the host resolved).
##   Never RPC-expose it: RPC intents go through spend()/earn_from()
##   with catalog amounts. Amounts are capped, keys validated.
## - Every request binds peer+match+action+request_id. Replay by the
##   same peer returns the stored receipt (no double debit/credit);
##   replay by another peer is rejected (no receipt/balance leak).
## - Claim keys (board revision / door id) are won once, host-side:
##   two players can never collect the same board or pay the same door.
## - Private balances NEVER enter shared state: public_snapshot has
##   no wallets; private_snapshot(peer) carries only that peer's
##   balance; host_snapshot() is host persistence only, never broadcast.
## - Denied spends are not receipted: retry with the same request_id
##   after earning is legal; only successes/claims are once-only.

const BOARD_PAY := 10 # Angelo rule: $10/board, fixed host-side
const MAX_BALANCE := 999999
const MAX_EARN_PER_EVENT := 10000
const MAX_PRICE := 999999
const MAX_ID_LEN := 96
const MAX_RECEIPTS := 8192 # oldest evicted; claims/earned stay guard

var match_id := ""
var wallets := {} # peer -> int, host-private
var prices := {} # action -> int, host catalog
var earn_rates := {} # source -> int, host catalog
var receipts := {} # JSON[peer,match,action,request] -> Dictionary
var request_owners := {} # request_id -> peer (anti-steal)
var claims := {} # claim_key -> peer (board/door won once)
var earned_keys := {} # JSON[match,key] -> true

func _init(p_match_id: String = "match") -> void:
	match_id = p_match_id if _valid_id(p_match_id) else "match"

static func _valid_id(s: String) -> bool:
	if s.is_empty() or s.length() > MAX_ID_LEN:
		return false
	for c in s:
		var ok := (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") \
			or (c >= "0" and c <= "9") or c in ":_-.+"
		if not ok:
			return false
	return true

func wallet(peer: int) -> int:
	return int(wallets.get(peer, 0))

## Host config only. Called at bind/setup time, never from a client.
func register_price(action: String, price: int) -> bool:
	if not _valid_id(action) or price < 0 or price > MAX_PRICE:
		return false
	prices[action] = price
	return true

func register_earn(source: String, amount: int) -> bool:
	if not _valid_id(source) or amount <= 0 or amount > MAX_EARN_PER_EVENT:
		return false
	earn_rates[source] = amount
	return true

func _bind(peer: int, action: String, request_id: String) -> String:
	if peer <= 0 or not _valid_id(action) or not _valid_id(request_id):
		return ""
	if request_owners.has(request_id) and int(request_owners[request_id]) != peer:
		return ""
	request_owners[request_id] = peer
	_trim(request_owners)
	return JSON.stringify([peer, match_id, action, request_id])

func _trim(d: Dictionary) -> void:
	while d.size() > MAX_RECEIPTS:
		d.erase(d.keys()[0])

func _store_receipt(rk: String, r: Dictionary) -> Dictionary:
	receipts[rk] = r.duplicate()
	_trim(receipts)
	return r

## Stored receipt for this exact peer+action+request, {} if none,
## request_not_yours if the id belongs to another peer.
func receipt_for(peer: int, action: String, request_id: String) -> Dictionary:
	var rk := _bind(peer, action, request_id)
	if rk == "":
		return {"ok": false, "reason": "request_not_yours"}
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	return {}

## HOST-INTERNAL credit. key once-only across ALL systems sharing
## this authority: same kill via door+grenades pays once total.
func earn(peer: int, amount: int, key: String) -> Dictionary:
	if peer <= 0 or amount <= 0 or amount > MAX_EARN_PER_EVENT \
			or not _valid_id(key):
		return {"ok": false, "reason": "bad_earn", "balance": wallet(peer)}
	var k := JSON.stringify([match_id, key])
	if earned_keys.has(k):
		return {"ok": false, "reason": "already_earned", "balance": wallet(peer)}
	var credited := mini(amount, MAX_BALANCE - wallet(peer))
	if credited <= 0:
		return {"ok": false, "reason": "wallet_full", "balance": wallet(peer)}
	earned_keys[k] = true
	wallets[peer] = wallet(peer) + credited
	return {"ok": true, "peer": peer, "amount": credited, "balance": wallet(peer)}

## Catalog credit: amount is host config, caller names only source.
func earn_from(peer: int, source: String, key: String) -> Dictionary:
	if not earn_rates.has(source):
		return {"ok": false, "reason": "no_rate", "balance": wallet(peer)}
	return earn(peer, int(earn_rates[source]), key)

## Generic catalog spend: the RPC-safe buy. Price from host catalog
## (unknown action fails closed), eligible computed host-side,
## claim_key won once when given.
func spend(peer: int, action: String, request_id: String,
		eligible: bool = true, claim_key: String = "") -> Dictionary:
	var rk := _bind(peer, action, request_id)
	if rk == "":
		return {"ok": false, "reason": "request_not_yours", "balance": wallet(peer)}
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	if not prices.has(action):
		return {"ok": false, "reason": "no_price", "peer": peer, "balance": wallet(peer)}
	if claim_key != "" and not _valid_id(claim_key):
		return {"ok": false, "reason": "bad_claim", "peer": peer, "balance": wallet(peer)}
	if claim_key != "" and claims.has(claim_key):
		return {"ok": false, "reason": "already_claimed", "peer": peer, "balance": wallet(peer)}
	if not eligible:
		return {"ok": false, "reason": "not_eligible", "peer": peer, "balance": wallet(peer)}
	var price := int(prices[action])
	if wallet(peer) < price:
		return {"ok": false, "reason": "insufficient", "peer": peer,
			"price": price, "balance": wallet(peer)}
	if claim_key != "":
		claims[claim_key] = peer
	wallets[peer] = wallet(peer) - price # payer only, never negative
	return _store_receipt(rk, {"ok": true, "peer": peer, "action": action,
		"price": price, "balance": wallet(peer)})

## Board repair: claim_key = "board:<window>:<revision>".
## First committer wins +BOARD_PAY. Legacy `pay` param IGNORED.
func commit_board(peer: int, claim_key: String, request_id: String, _pay := BOARD_PAY) -> Dictionary:
	if not _valid_id(claim_key):
		return {"ok": false, "reason": "bad_claim", "balance": wallet(peer)}
	var rk := _bind(peer, "board", request_id)
	if rk == "":
		return {"ok": false, "reason": "request_not_yours", "balance": wallet(peer)}
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	if claims.has(claim_key):
		return {"ok": false, "reason": "already_claimed", "peer": peer, "balance": wallet(peer)}
	claims[claim_key] = peer
	wallets[peer] = mini(MAX_BALANCE, wallet(peer) + BOARD_PAY)
	return _store_receipt(rk, {"ok": true, "peer": peer, "pay": BOARD_PAY,
		"balance": wallet(peer)})

## Paid door: claim_key = "door:<id>". Only payer debited, once.
## Catalog price wins over legacy `price` param; in_range host-side.
func buy_door(peer: int, claim_key: String, price: int, request_id: String, in_range: bool) -> Dictionary:
	if not _valid_id(claim_key):
		return {"ok": false, "reason": "bad_claim", "balance": wallet(peer)}
	var host_price := int(prices.get(claim_key, clampi(price, 0, MAX_PRICE)))
	var rk := _bind(peer, "door", request_id)
	if rk == "":
		return {"ok": false, "reason": "request_not_yours", "balance": wallet(peer)}
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	if claims.has(claim_key):
		return {"ok": false, "reason": "already_open", "peer": peer, "balance": wallet(peer)}
	if not in_range:
		return {"ok": false, "reason": "out_of_range", "peer": peer, "balance": wallet(peer)}
	if wallet(peer) < host_price:
		return {"ok": false, "reason": "insufficient", "peer": peer,
			"price": host_price, "balance": wallet(peer)}
	claims[claim_key] = peer
	wallets[peer] = wallet(peer) - host_price
	return _store_receipt(rk, {"ok": true, "peer": peer, "price": host_price,
		"balance": wallet(peer)})

func is_claimed(claim_key: String) -> bool:
	return claims.has(claim_key)

## Host-only restore (late-join host state / solo migration phase 2).
func restore_wallet(peer: int, amount: int) -> void:
	if peer > 0:
		wallets[peer] = clampi(amount, 0, MAX_BALANCE)

## Shared state: claims only, NO private balances.
func public_snapshot() -> Dictionary:
	return {"match_id": match_id, "claims": claims.duplicate(true)}

## Per-peer state: only their own balance.
func private_snapshot(peer: int) -> Dictionary:
	return {"match_id": match_id, "peer": peer, "balance": wallet(peer)}

## HOST persistence only. Never broadcast: every balance inside.
func host_snapshot() -> Dictionary:
	return {"match_id": match_id, "wallets": wallets.duplicate(true),
		"claims": claims.duplicate(true)}

func apply_host_snapshot(data: Dictionary) -> void:
	wallets = {}
	for k in (data.get("wallets", {}) as Dictionary):
		restore_wallet(int(k), int(data["wallets"][k]))
	claims = (data.get("claims", {}) as Dictionary).duplicate(true)
