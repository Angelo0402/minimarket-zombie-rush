extends Node3D
## Paid progression door, co-op (PRUEBA, Angelo 2026-12-18).
## Host-authoritative logic: price lives here (host config, tunable),
## payer is the authenticated peer id passed by the session layer --
## never a client-supplied balance or price. Only the payer is debited,
## door opens for everyone, rounds NEVER auto-open it. Replay-safe:
## same request_id returns the stored receipt, no second debit.
## Price is a fixture default until Angelo sets it by playing.
signal door_opened(door_id: String, payer: int)
signal buy_denied(peer: int, reason: String)

const DEFAULT_PRICE := 500 # fixture only, Angelo tunes by playing

var doors := {} # id -> {price:int, open:bool, payer:int}
var wallets := {} # peer -> int, starts $0 (Angelo rule)
var receipts := {} # request_id -> Dictionary (idempotent replay)
var earned_keys := {} # earn idempotency keys (last-hit / repair pay)
var door_node: MeshInstance3D
var label: Label3D
var cash_player: AudioStreamPlayer
var cash_cue_count := 0
var denied_cue_count := 0

func _init() -> void:
	add_door("gate_a", DEFAULT_PRICE)

func _ready() -> void:
	cash_player = AudioStreamPlayer.new()
	cash_player.stream = load("res://audio/cashin_coins.ogg")
	add_child(cash_player)
	_build_visual()

func add_door(door_id: String, price: int) -> void:
	doors[door_id] = {"price": maxi(0, price), "open": false, "payer": 0}

func wallet(peer: int) -> int:
	return int(wallets.get(peer, 0))

## Host credits a pocket: last-hit kill pay, board repair +$10, etc.
## key makes it once-only (same kill/repair never pays twice).
func earn(peer: int, amount: int, key: String) -> Dictionary:
	if peer <= 0 or amount <= 0:
		return {"ok": false, "reason": "bad_earn"}
	if earned_keys.has(key):
		return {"ok": false, "reason": "already_earned", "balance": wallet(peer)}
	earned_keys[key] = true
	wallets[peer] = wallet(peer) + amount
	return {"ok": true, "peer": peer, "amount": amount, "balance": wallet(peer)}

## The buy. in_range/eligible is decided host-side (distance to door).
func buy(peer: int, door_id: String, request_id: String, in_range: bool) -> Dictionary:
	if receipts.has(request_id):
		return (receipts[request_id] as Dictionary).duplicate()
	var r := _buy_once(peer, door_id, in_range)
	receipts[request_id] = r.duplicate()
	return r

func _buy_once(peer: int, door_id: String, in_range: bool) -> Dictionary:
	if not doors.has(door_id):
		return _deny(peer, "no_door")
	var d: Dictionary = doors[door_id]
	if bool(d["open"]):
		return _deny(peer, "already_open")
	if not in_range:
		return _deny(peer, "out_of_range")
	var price := int(d["price"])
	if wallet(peer) < price:
		return _deny(peer, "insufficient", price)
	wallets[peer] = wallet(peer) - price # only payer debited
	d["open"] = true
	d["payer"] = peer
	_sync_visual()
	cash_cue_count += 1
	if cash_player and is_inside_tree():
		cash_player.play()
	door_opened.emit(door_id, peer)
	return {"ok": true, "door": door_id, "payer": peer, "price": price, "balance": wallet(peer)}

func _deny(peer: int, reason: String, price := 0) -> Dictionary:
	denied_cue_count += 1
	buy_denied.emit(peer, reason)
	return {"ok": false, "reason": reason, "peer": peer, "price": price, "balance": wallet(peer)}

## Round advance must never open a paid door (Angelo rule).
func on_round_advanced(_round_no: int) -> void:
	pass

func is_open(door_id: String) -> bool:
	return doors.has(door_id) and bool(doors[door_id]["open"])

## Late-join / reconnect snapshot: doors + wallets, no receipts needed
## client-side; host keeps receipts for replay protection.
func snapshot() -> Dictionary:
	return {"doors": doors.duplicate(true), "wallets": wallets.duplicate(true)}

func apply_snapshot(data: Dictionary) -> void:
	doors = (data.get("doors", {}) as Dictionary).duplicate(true)
	wallets = {}
	for k in (data.get("wallets", {}) as Dictionary):
		wallets[int(k)] = int(data["wallets"][k])
	_sync_visual()

# --- visual: readable steel gate, price in English, slides open ---
func _build_visual() -> void:
	if door_node:
		return
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.16, 0.18, 0.24)
	for x in [-1.05, 1.05]:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.25, 2.6, 0.3)
		post.mesh = pb
		post.material_override = frame_mat
		post.position = Vector3(x, 1.3, 0)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(post)
	door_node = MeshInstance3D.new()
	var db := BoxMesh.new()
	db.size = Vector3(1.9, 2.4, 0.12)
	door_node.mesh = db
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.55, 0.2, 0.16)
	dm.metallic = 0.4
	dm.roughness = 0.5
	door_node.material_override = dm
	door_node.position = Vector3(0, 1.2, 0)
	door_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(door_node)
	label = Label3D.new()
	label.position = Vector3(0, 2.85, 0.1)
	label.font_size = 96
	label.pixel_size = 0.004
	label.modulate = Color(1, 0.85, 0.3)
	label.outline_size = 12
	add_child(label)
	_sync_visual()

func _sync_visual() -> void:
	if not door_node:
		return
	var d: Dictionary = doors.get("gate_a", {"price": DEFAULT_PRICE, "open": false})
	var open := bool(d["open"])
	label.text = "OPEN" if open else "DOOR  $%d" % int(d["price"])
	label.modulate = Color(0.4, 1, 0.5) if open else Color(1, 0.85, 0.3)
	if is_inside_tree():
		var t := create_tween().bind_node(self)
		t.tween_property(door_node, "position:x", -1.85 if open else 0.0, 0.6) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		door_node.position.x = -1.85 if open else 0.0
