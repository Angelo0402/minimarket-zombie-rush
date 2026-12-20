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

var counts := {} # peer -> int
var wallets := {} # peer -> int (own pocket; unify w/ paid_door later)
var receipts := {}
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

func count(peer: int) -> int:
	return int(counts.get(peer, 0))

func wallet(peer: int) -> int:
	return int(wallets.get(peer, 0))

func earn(peer: int, amount: int, key: String) -> Dictionary:
	if receipts.has(key):
		return (receipts[key] as Dictionary).duplicate()
	var r := {"ok": peer > 0 and amount > 0}
	if r.ok:
		wallets[peer] = wallet(peer) + amount
		r["balance"] = wallet(peer)
	receipts[key] = r.duplicate()
	return r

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
	if receipts.has(request_id):
		return (receipts[request_id] as Dictionary).duplicate()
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
	receipts[request_id] = r.duplicate()
	_sync()
	return r

func buy_extra(peer: int, request_id: String, in_range: bool) -> Dictionary:
	if receipts.has(request_id):
		return (receipts[request_id] as Dictionary).duplicate()
	var r: Dictionary
	if not in_range:
		r = _deny(peer, "out_of_range")
	elif count(peer) >= MAX_CARRY:
		r = _deny(peer, "full")
	elif wallet(peer) < BUY_PRICE:
		r = _deny(peer, "insufficient")
	else:
		wallets[peer] = wallet(peer) - BUY_PRICE # payer only
		counts[peer] = count(peer) + 1
		r = {"ok": true, "peer": peer, "count": count(peer),
			"price": BUY_PRICE, "balance": wallet(peer)}
	receipts[request_id] = r.duplicate()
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

func snapshot() -> Dictionary:
	return {"counts": counts.duplicate(true),
		"wallets": wallets.duplicate(true)}

func apply_snapshot(data: Dictionary) -> void:
	counts = {}
	for k in (data.get("counts", {}) as Dictionary):
		counts[int(k)] = int(data["counts"][k])
	wallets = {}
	for k in (data.get("wallets", {}) as Dictionary):
		wallets[int(k)] = int(data["wallets"][k])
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
		label.text = "GRENADES  " + ("  ".join(parts) if parts else "x2")
