extends Node3D
## Zone gates PRUEBA (asiento 4/6, mundo gigante): paid gates between
## districts, VISUAL ONLY. No wallet, no debit, no round logic here --
## money/gameplay stays with coop/paid_door.gd (Dot). This node only
## draws the gate, shows its price on a small physical plaque (no big
## floating letters, Angelo rule), and mirrors closed/open state.
##
## Hook for existing gameplay (no main.gd edit needed to adopt):
##   gates.gate_interact_requested.connect(func(id, price): ...)
##     -> gameplay decides range + calls paid_door.buy(peer, id, req, in_range)
##   gates.sync_from_paid_door(paid_door)  # after buy / snapshot / late join
##   gates.set_gate_open("gate_a", true)   # or drive state directly
## First gate id/price match coop/paid_door.gd ("gate_a", 500 fixture);
## later prices are fixtures too -- Angelo tunes by playing.

signal gate_interact_requested(gate_id: String, price: int)
signal gate_state_changed(gate_id: String, open: bool)

const DEFAULT_GATES: Array[Dictionary] = [
	{"id": "gate_a", "price": 500, "from": "Minimarket Street", "to": "Service Yard"},
	{"id": "gate_b", "price": 750, "from": "Service Yard", "to": "Frozen Depot"},
	{"id": "gate_c", "price": 1000, "from": "Frozen Depot", "to": "Boiler Tunnels"},
]
const PANEL_W := 2.6
const PANEL_H := 2.7
const SLIDE_X := -2.75 # panel parks inside the left fence line when open
const CLOSED_LAMP := Color("#ff5a3c")
const OPEN_LAMP := Color("#51ff8a")

var gates := {} # id -> {price, open, from, to, root, panel, plaque, lamp, blocker}
var use_blocker := true # environment collision; gameplay may disable

func _init() -> void: # state exists before _ready, gameplay can sync early
	if gates.is_empty():
		for i in DEFAULT_GATES.size():
			var d: Dictionary = DEFAULT_GATES[i]
			add_gate(String(d.id), int(d.price), Vector3(float(i) * 8.0, 0, 0), 0.0,
				String(d.from), String(d.to))

## Add one gate at a world spot. rot_y faces the plaque toward +Z rotated.
func add_gate(gate_id: String, price: int, pos: Vector3, rot_y := 0.0,
		from_zone := "", to_zone := "") -> Node3D:
	if gates.has(gate_id):
		return gates[gate_id].root
	var root := Node3D.new()
	root.name = "ZoneGate_" + gate_id
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)
	var steel := _mat(Color("#2b3442"), 0.55, 0.35)
	var dark := _mat(Color("#161c26"), 0.7, 0.2)
	# Posts + lintel frame the opening; short fence stubs read as district edge.
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(sx * (PANEL_W * 0.5 + 0.18), 1.55, 0), Vector3(0.34, 3.1, 0.42), steel)
		_box(root, Vector3(sx * (PANEL_W * 0.5 + 1.15), 1.05, 0), Vector3(1.7, 2.1, 0.1), dark)
		_box(root, Vector3(sx * (PANEL_W * 0.5 + 0.18), 3.18, 0), Vector3(0.44, 0.16, 0.52), dark)
	_box(root, Vector3(0, 3.02, 0), Vector3(PANEL_W + 0.7, 0.3, 0.42), steel)
	# Sliding panel: slatted steel, hazard stripe low, no letters on it.
	var panel := Node3D.new()
	panel.name = "Panel"
	root.add_child(panel)
	var panel_mat := _mat(Color("#5c2e28"), 0.45, 0.5)
	for i in 6:
		_box(panel, Vector3(0, 0.32 + float(i) * 0.44, 0), Vector3(PANEL_W, 0.36, 0.12), panel_mat)
	_box(panel, Vector3(0, 0.16, 0.08), Vector3(PANEL_W, 0.18, 0.04), _mat(Color("#e8b93c"), 0.5, 0.6))
	_box(panel, Vector3(PANEL_W * 0.5 - 0.22, 1.35, 0.12), Vector3(0.1, 0.7, 0.08), steel)
	# Small price plaque bolted on the right post (physical sign, not floating).
	_box(root, Vector3(PANEL_W * 0.5 + 0.18, 2.05, 0.24), Vector3(0.78, 0.52, 0.05), dark)
	var plaque := Label3D.new()
	plaque.name = "PricePlaque"
	plaque.position = Vector3(PANEL_W * 0.5 + 0.18, 2.05, 0.28)
	plaque.font_size = 96
	plaque.pixel_size = 0.0022 # ~0.21 m tall text: readable up close, never giant
	plaque.modulate = Color("#ffd76a")
	plaque.outline_size = 10
	plaque.outline_modulate = Color(0, 0, 0, 0.85)
	root.add_child(plaque)
	# State lamp on the lintel: red closed, green open (color = state).
	var lamp := MeshInstance3D.new()
	lamp.name = "StateLamp"
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	lamp.mesh = sphere
	lamp.position = Vector3(0, 3.02, 0.28)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lamp)
	# Environment blocker so a closed gate is not walk-through scenery.
	var blocker := StaticBody3D.new()
	blocker.name = "Blocker"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(PANEL_W + 0.3, PANEL_H, 0.4)
	shape.shape = box
	shape.position = Vector3(0, PANEL_H * 0.5, 0)
	blocker.add_child(shape)
	root.add_child(blocker)
	gates[gate_id] = {"price": maxi(0, price), "open": false, "from": from_zone,
		"to": to_zone, "root": root, "panel": panel, "plaque": plaque,
		"lamp": lamp, "blocker": blocker}
	_sync(gate_id, false)
	return root

func price_of(gate_id: String) -> int:
	return int(gates[gate_id].price) if gates.has(gate_id) else -1

func is_open(gate_id: String) -> bool:
	return gates.has(gate_id) and bool(gates[gate_id].open)

func price_text(gate_id: String) -> String:
	if not gates.has(gate_id):
		return ""
	return "OPEN" if is_open(gate_id) else "$%d" % price_of(gate_id)

## Gameplay may retune a price; plaque follows at once.
func set_price(gate_id: String, price: int) -> void:
	if gates.has(gate_id):
		gates[gate_id].price = maxi(0, price)
		_sync(gate_id, false)

## Visual state only. Opening here never charges anyone.
func set_gate_open(gate_id: String, open: bool, animate := true) -> void:
	if not gates.has(gate_id) or bool(gates[gate_id].open) == open:
		return
	gates[gate_id].open = open
	_sync(gate_id, animate)
	gate_state_changed.emit(gate_id, open)

## Player asked to interact (button/tap routed by gameplay or HUD).
## Emits the hook signal when closed; gameplay owns range + payment.
## Returns true when the request was emitted. Never opens by itself.
func request_interact(gate_id: String) -> bool:
	if not gates.has(gate_id) or is_open(gate_id):
		return false
	gate_interact_requested.emit(gate_id, price_of(gate_id))
	return true

## Mirror authoritative state from coop/paid_door.gd (duck-typed, so no
## hard dependency): price + open per gate id it knows. Call after a
## buy, a snapshot apply, or late join.
func sync_from_paid_door(door: Node) -> void:
	if door == null or not door.has_method("is_open"):
		return
	var known: Dictionary = door.get("doors") if door.get("doors") is Dictionary else {}
	for gate_id in gates:
		if known.has(gate_id):
			gates[gate_id].price = maxi(0, int(known[gate_id].get("price", price_of(gate_id))))
		set_gate_open(gate_id, bool(door.is_open(gate_id)))
		_sync(gate_id, true)

func _sync(gate_id: String, animate: bool) -> void:
	var g: Dictionary = gates[gate_id]
	var open := bool(g.open)
	(g.plaque as Label3D).text = price_text(gate_id)
	(g.plaque as Label3D).modulate = OPEN_LAMP if open else Color("#ffd76a")
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = OPEN_LAMP if open else CLOSED_LAMP
	lamp_mat.emission_enabled = true
	lamp_mat.emission = lamp_mat.albedo_color
	lamp_mat.emission_energy_multiplier = 1.6
	(g.lamp as MeshInstance3D).material_override = lamp_mat
	(g.blocker as StaticBody3D).collision_layer = 0 if (open or not use_blocker) else 1
	var target_x := SLIDE_X if open else 0.0
	var panel := g.panel as Node3D
	if animate and is_inside_tree():
		create_tween().bind_node(panel).tween_property(panel, "position:x", target_x, 0.6) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		panel.position.x = target_x

func _mat(c: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
