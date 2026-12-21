extends SceneTree
## Zone gates visual PRUEBA: price plaque + closed/open state + hook signal.
## Proves the visual never pays/opens by itself, and that it mirrors the
## existing coop/paid_door.gd authority after a real buy there.
const ZoneGates := preload("res://levels/zone_gates.gd")
const PaidDoor := preload("res://coop/paid_door.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("ZONE_GATE ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	var z = ZoneGates.new()
	root.add_child(z) # _ready builds the 3 default district gates
	check("three_gates", z.gates.size() == 3)
	check("gate_a_price_500", z.price_of("gate_a") == 500)
	check("prices_escalate", z.price_of("gate_b") == 750 and z.price_of("gate_c") == 1000)
	check("starts_closed", not z.is_open("gate_a") and not z.is_open("gate_b"))
	check("plaque_shows_price", z.gates["gate_a"].plaque.text == "$500"
		and z.gates["gate_c"].plaque.text == "$1000")
	check("plaque_not_giant", z.gates["gate_a"].plaque.pixel_size <= 0.003)
	check("panel_shut_blocker_on", z.gates["gate_a"].panel.position.x == 0.0
		and z.gates["gate_a"].blocker.collision_layer == 1)
	# Hook: request emits id+price, but visual alone never opens/charges.
	var seen: Array = []
	z.gate_interact_requested.connect(func(id: String, price: int) -> void: seen.append([id, price]))
	check("request_emits_hook", z.request_interact("gate_a") and seen == [["gate_a", 500]])
	check("request_does_not_open", not z.is_open("gate_a"))
	check("unknown_gate_safe", not z.request_interact("nope") and z.price_of("nope") == -1)
	# Price retune follows on the plaque at once.
	z.set_price("gate_b", 650)
	check("set_price_plaque", z.price_of("gate_b") == 650 and z.gates["gate_b"].plaque.text == "$650")
	# Open state: plaque, panel, blocker, lamp all flip; request stops.
	z.set_gate_open("gate_a", true, false)
	check("open_state", z.is_open("gate_a") and z.price_text("gate_a") == "OPEN"
		and z.gates["gate_a"].plaque.text == "OPEN")
	check("open_panel_blocker", z.gates["gate_a"].panel.position.x < -2.0
		and z.gates["gate_a"].blocker.collision_layer == 0)
	check("open_no_request", not z.request_interact("gate_a") and seen.size() == 1)
	# Close again (round reset / snapshot): everything returns.
	z.set_gate_open("gate_a", false, false)
	check("reclosed", not z.is_open("gate_a") and z.gates["gate_a"].plaque.text == "$500"
		and z.gates["gate_a"].panel.position.x == 0.0
		and z.gates["gate_a"].blocker.collision_layer == 1)
	# Existing gameplay authority: real buy in paid_door, visual mirrors it.
	var d = PaidDoor.new()
	root.add_child(d)
	d.earn(1, 600, "kill:zg1")
	check("buy_in_paid_door", bool(d.buy(1, "gate_a", "zg-r1", true).ok) and d.wallet(1) == 100)
	z.sync_from_paid_door(d)
	check("sync_opens_visual", z.is_open("gate_a") and z.gates["gate_a"].plaque.text == "OPEN")
	check("sync_keeps_others_closed", not z.is_open("gate_b") and not z.is_open("gate_c"))
	print("ZONE_GATE RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
