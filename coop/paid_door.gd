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
const Authority := preload("res://coop/authority.gd")

var doors := {} # id -> {price:int, open:bool, payer:int}
# SINGLE wallet (bloque7): no local wallets/receipts/earned dicts.
# Standalone default is its own Authority; coop_map binds the shared
# match authority so door/grenades/barricade spend the SAME pocket.
var authority = Authority.new("coop-door-standalone")
var door_node: MeshInstance3D
var label: Label3D
var cash_player: AudioStreamPlayer
var cash_cue_count := 0
var denied_cue_count := 0

func _init() -> void:
	add_door("gate_a", DEFAULT_PRICE)

## Host binds the one match wallet; door prices enter its catalog.
func bind_authority(auth) -> void:
	authority = auth
	for door_id in doors:
		authority.register_price("door:" + door_id, int(doors[door_id]["price"]))

func _ready() -> void:
	cash_player = AudioStreamPlayer.new()
	cash_player.stream = load("res://audio/cashin_coins.ogg")
	add_child(cash_player)
	_build_visual()

func add_door(door_id: String, price: int) -> void:
	doors[door_id] = {"price": maxi(0, price), "open": false, "payer": 0}
	authority.register_price("door:" + door_id, maxi(0, price))

func wallet(peer: int) -> int:
	return authority.wallet(peer)

## Host credits the shared pocket (host-internal, never RPC-exposed).
## Same earn key via any system pays once total.
func earn(peer: int, amount: int, key: String) -> Dictionary:
	return authority.earn(peer, amount, key)

## The buy: intent only. Price from authority catalog, in_range is
## computed host-side, receipt binds peer+action+request (a replay
## by another peer is rejected, never returns the payer's receipt).
func buy(peer: int, door_id: String, request_id: String, in_range: bool) -> Dictionary:
	var action := "door:" + door_id
	var prior: Dictionary = authority.receipt_for(peer, action, request_id)
	if not prior.is_empty():
		if prior.get("ok", false):
			prior["door"] = door_id
			prior["payer"] = peer
		return prior
	if not doors.has(door_id):
		return _deny(peer, "no_door")
	var d: Dictionary = doors[door_id]
	if bool(d["open"]):
		return _deny(peer, "already_open")
	if not in_range:
		return _deny(peer, "out_of_range", int(d["price"]))
	var r: Dictionary = authority.spend(peer, action, request_id, true, action)
	if not r.get("ok", false):
		return _deny(peer, String(r.get("reason", "insufficient")), int(d["price"]))
	var price := int(r["price"])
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

## Public snapshot: doors only, NO balances (bloque7 privacy fix;
## old snapshot broadcast every wallet to every peer).
func snapshot() -> Dictionary:
	return {"doors": doors.duplicate(true)}

## HOST persistence only: doors + authority wallets. Never broadcast;
## a late joiner gets snapshot() + authority.private_snapshot(peer).
func host_snapshot() -> Dictionary:
	return {"doors": doors.duplicate(true),
		"wallets": authority.host_snapshot()["wallets"]}

func apply_snapshot(data: Dictionary) -> void:
	doors = (data.get("doors", {}) as Dictionary).duplicate(true)
	for door_id in doors:
		authority.register_price("door:" + door_id, int(doors[door_id].get("price", DEFAULT_PRICE)))
	if data.has("wallets"): # host restore path only
		authority.apply_host_snapshot(data)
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
	label.text = "" # Angelo: no letters on doors, color = state
	label.modulate = Color(0.4, 1, 0.5) if open else Color(1, 0.85, 0.3)
	if is_inside_tree():
		var t := create_tween().bind_node(self)
		t.tween_property(door_node, "position:x", -1.85 if open else 0.0, 0.6) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		door_node.position.x = -1.85 if open else 0.0
