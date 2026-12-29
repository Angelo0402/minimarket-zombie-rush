extends Node

## Companion Minimarket PRUEBA — autoload aditivo (1 línea en project.godot).
## No toca main.gd ni lane Dot. Arma orders + bot + visual + panel.
## Órdenes: teclas 1-4 / F1-F4, D-pad arriba/abajo/izq/der =
## FOLLOW / HOLD / REVIVE / ATTACK.

const OrdersScript := preload("res://companion/companion_orders.gd")
const BotScript := preload("res://companion/companion_bot.gd")
const VisualScript := preload("res://companion/companion_visual.gd")
const PanelScript := preload("res://companion/companion_panel.gd")

var _orders: Node
var _bot: Node3D
var _panel: CanvasLayer
var _spawned: bool = false


func _ready() -> void:
	_orders = OrdersScript.new()
	_orders.consume_input = true
	add_child(_orders)
	_panel = PanelScript.new()
	add_child(_panel)
	_orders.order_changed.connect(_on_order_changed)
	# Spawn diferido: espera a que la escena de juego exista.
	await get_tree().process_frame
	_try_spawn()


func _try_spawn() -> void:
	if _spawned:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	_bot = BotScript.new()
	_bot.add_child(VisualScript.new())
	scene.add_child(_bot)
	# Nace junto al jugador si se encuentra; si no, en origen (PRUEBA).
	for group_name in ["player", "players", "local_player", "operator"]:
		var nodes := get_tree().get_nodes_in_group(group_name)
		if not nodes.is_empty() and nodes[0] is Node3D:
			_bot.global_position = (nodes[0] as Node3D).global_position + Vector3(1.5, 0.0, 1.5)
			break
	_bot.kill_registered.connect(_on_kill)
	_bot.revive_completed.connect(func(_t): _panel.add_log("REVIVE ok"))
	_spawned = true
	_panel.set_order("FOLLOW")
	_panel.add_log("COMPANION PRUEBA listo")


func _on_order_changed(order: int) -> void:
	if _bot != null:
		_bot.set_order(order)
	var names := ["FOLLOW", "HOLD", "REVIVE", "ATTACK"]
	_panel.set_order(names[clampi(order, 0, 3)])
	_panel.add_log(names[clampi(order, 0, 3)])


func _on_kill(wallet: int, kills: int) -> void:
	_panel.set_money(wallet)
	_panel.set_kills(kills)
	_panel.add_log("kill propio")
