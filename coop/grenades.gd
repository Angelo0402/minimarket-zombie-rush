extends Node3D
## Co-op grenades (PRUEBA, Angelo 2026-12-18): everyone starts each
## round with 2, extras buyable with own money. Host-authoritative:
## peer id comes from session layer, price/cap live here (fixture,
## Angelo tunes by playing). Round grant is top-up to at least 2 --
## bought extras above 2 survive, unused do not stack +2 forever.
## Angelo confirm top-up vs +2. Replay-safe by request/round keys.
signal grenade_thrown(peer: int, left: int)
signal grenade_denied(peer: int, reason: String)

const ROUND_GRANT := 2
const BUY_PRICE := 250 # fixture only
const MAX_CARRY := 4 # fixture cap, anti-hoard

const Authority := preload("res://coop/authority.gd")
const BUY_ACTION := "grenade_extra"

var counts := {} # peer -> int
# SINGLE wallet (bloque7): delegates to the shared match authority.
var authority = Authority.new("coop-grenades-standalone")
var receipts := {} # throw receipts only, keyed peer+request
var granted_rounds := {} # "peer:round" -> true
var downed := {}
var active := 0 # live projectiles, capped
const MAX_ACTIVE := 8
var label: Label3D
var boom: MeshInstance3D
var boom_t := 0.0
var cue_count := 0
var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.stream = load("res://audio/grenade_arcade.wav")
	add_child(player)
	label = Label3D.new()
	label.position = Vector3(0, 2.2, 0)
	label.font_size = 96
	label.pixel_size = 0.004
	label.modulate = Color(0.6, 1, 0.5)
	label.outline_size = 12
	add_child(label)
	boom = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	boom.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.55, 0.15, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(1, 0.45, 0.1)
	m.emission_energy_multiplier = 2.0
	boom.material_override = m
	boom.position = Vector3(0, 0.6, -1.5)
	boom.visible = false
	boom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boom)
	_sync()

func _init() -> void:
	authority.register_price(BUY_ACTION, BUY_PRICE)

## Host binds the one match wallet; grenade price enters its catalog.
func bind_authority(auth) -> void:
	authority = auth
	authority.register_price(BUY_ACTION, BUY_PRICE)

func count(peer: int) -> int:
	return int(counts.get(peer, 0))

func wallet(peer: int) -> int:
	return authority.wallet(peer)

## Host-internal credit into the shared pocket; earn key once-only
## across systems (old code shared one receipts dict across earn/
## buy/throw, so an earn key could replay as a free buy receipt).
func earn(peer: int, amount: int, key: String) -> Dictionary:
	return authority.earn(peer, amount, key)

## Round start: top-up every roster peer to at least 2, once per
## peer+round. Late joiner calls grant_round for current round once.
func grant_round(round_no: int, peers: Array) -> Dictionary:
	var out := {}
	for p in peers:
		var peer := int(p)
		var key := "%d:%d" % [peer, round_no]
		if granted_rounds.has(key):
			out[peer] = count(peer)
			continue
		granted_rounds[key] = true
		counts[peer] = maxi(count(peer), ROUND_GRANT)
		out[peer] = count(peer)
	_sync()
	return out

func set_downed(peer: int, is_downed: bool) -> void:
	downed[peer] = is_downed # count kept, revive gives no refill

func throw_grenade(peer: int, request_id: String) -> Dictionary:
	# Receipt binds peer+request: another peer replaying the id gets
	# request_not_yours, never the thrower's ok receipt.
	if peer <= 0 or request_id.is_empty() or request_id.length() > 96:
		return _deny(peer, "bad_request")
	var rk := JSON.stringify([peer, "throw", request_id])
	for k in receipts:
		var parts: Array = JSON.parse_string(k)
		if parts[2] == request_id and int(parts[0]) != peer:
			return _deny(peer, "request_not_yours")
	if receipts.has(rk):
		return (receipts[rk] as Dictionary).duplicate()
	var r: Dictionary
	if bool(downed.get(peer, false)):
		r = _deny(peer, "downed")
	elif count(peer) <= 0:
		r = _deny(peer, "empty")
	elif active >= MAX_ACTIVE:
		r = _deny(peer, "too_many_active")
	else:
		counts[peer] = count(peer) - 1
		active += 1
		cue_count += 1
		if player and is_inside_tree():
			player.play()
		boom_t = 0.45
		if boom:
			boom.visible = true
			boom.scale = Vector3.ONE * 0.4
		grenade_thrown.emit(peer, count(peer))
		r = {"ok": true, "peer": peer, "left": count(peer)}
	if r.get("ok", false):
		receipts[rk] = r.duplicate()
		while receipts.size() > 8192:
			receipts.erase(receipts.keys()[0])
	_sync()
	return r

func buy_extra(peer: int, request_id: String, in_range: bool) -> Dictionary:
	var prior: Dictionary = authority.receipt_for(peer, BUY_ACTION, request_id)
	if not prior.is_empty():
		if prior.get("ok", false):
			prior["count"] = count(peer)
		return prior
	if not in_range:
		return _deny(peer, "out_of_range")
	if count(peer) >= MAX_CARRY:
		return _deny(peer, "full")
	var r: Dictionary = authority.spend(peer, BUY_ACTION, request_id, true)
	if not r.get("ok", false):
		return _deny(peer, String(r.get("reason", "insufficient")))
	counts[peer] = count(peer) + 1 # payer only, debited by authority
	r["count"] = count(peer)
	_sync()
	return r

func _deny(peer: int, reason: String) -> Dictionary:
	grenade_denied.emit(peer, reason)
	return {"ok": false, "peer": peer, "reason": reason,
		"count": count(peer), "balance": wallet(peer)}

## Explosion resolved host-side; frees an active slot. Crawler rule
## (round 6+, finish blow pays/blocks) stays in enemy logic, later.
func resolve_explosion() -> void:
	active = maxi(0, active - 1)

## Public snapshot: counts only, NO balances (bloque7 privacy fix).
func snapshot() -> Dictionary:
	return {"counts": counts.duplicate(true)}

## HOST persistence only. Never broadcast.
func host_snapshot() -> Dictionary:
	return {"counts": counts.duplicate(true),
		"wallets": authority.host_snapshot()["wallets"]}

func apply_snapshot(data: Dictionary) -> void:
	counts = {}
	for k in (data.get("counts", {}) as Dictionary):
		counts[int(k)] = int(data["counts"][k])
	if data.has("wallets"): # host restore path only
		authority.apply_host_snapshot(data)
	_sync()

func _process(delta: float) -> void:
	if boom_t > 0.0 and boom:
		boom_t -= delta
		boom.scale += Vector3.ONE * delta * 6.0
		if boom_t <= 0.0:
			boom.visible = false
			resolve_explosion()

func _sync() -> void:
	if label:
		var parts: Array[String] = []
		var peers := counts.keys()
		peers.sort()
		for p in peers:
			parts.append("P%d x%d" % [int(p), count(int(p))])
		label.text = ""
