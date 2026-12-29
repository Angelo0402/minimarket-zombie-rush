extends Node
## Companion orders (PRUEBA, Angelo 2026-12-29) — Sesión/Red.
## Módulo aditivo: no se auto-conecta a main.gd ni a la escena.
## Quien lo integre lo instancia y escucha `order_changed`.
## Sin UI y sin letras grandes: esto solo emite la orden.
##
## Controles dev (teclado): 1/F1 FOLLOW, 2/F2 HOLD,
## 3/F3 REVIVE, 4/F4 ATTACK.
## Gamepad (D-pad): arriba FOLLOW, abajo HOLD,
## izquierda REVIVE, derecha ATTACK.
##
## Guard co-op: con multiplayer activo solo el host/servidor
## emite órdenes. Un cliente que pulse la tecla la ignora.
## En solitario (sin peer) funciona normal para probar.
##
## Dinero: `companion_money` es propio del companion.
## Nunca lee ni toca la cartera del jugador.

signal order_changed(order: int)
signal money_changed(balance: int)

enum Order { FOLLOW, HOLD, REVIVE, ATTACK }

## Apagar para que la IA u otro sistema mande sin input local.
@export var accept_input: bool = true
## -1 = cualquier mando. Fijar un device si hay varios mandos.
@export var joypad_device: int = -1
## Solo activar cuando este nodo exista con el MISMO NodePath
## en host y clientes. Apagado = cero tráfico de red.
@export var sync_enabled: bool = false
## Apagado = no roba el input a HUD/armas. La integración decide.
@export var consume_input: bool = false

var current_order: int = Order.FOLLOW
var companion_money: int = 0


func _unhandled_input(event: InputEvent) -> void:
	if not accept_input:
		return
	var order := -1
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		# physical_keycode: la tecla vale igual en otro layout.
		match key.physical_keycode:
			KEY_1, KEY_F1:
				order = Order.FOLLOW
			KEY_2, KEY_F2:
				order = Order.HOLD
			KEY_3, KEY_F3:
				order = Order.REVIVE
			KEY_4, KEY_F4:
				order = Order.ATTACK
	elif event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		if not joy.pressed:
			return
		if joypad_device >= 0 and joy.device != joypad_device:
			return
		match joy.button_index:
			JOY_BUTTON_DPAD_UP:
				order = Order.FOLLOW
			JOY_BUTTON_DPAD_DOWN:
				order = Order.HOLD
			JOY_BUTTON_DPAD_LEFT:
				order = Order.REVIVE
			JOY_BUTTON_DPAD_RIGHT:
				order = Order.ATTACK
	if order < 0:
		return
	if set_order(order) and consume_input:
		get_viewport().set_input_as_handled()


## Único punto de emisión local. Devuelve false si el guard
## co-op lo bloquea, la orden es inválida o ya estaba puesta.
func set_order(order: int) -> bool:
	if order < Order.FOLLOW or order > Order.ATTACK:
		return false
	if not _is_host_or_offline():
		return false
	if order == current_order:
		return false
	current_order = order
	order_changed.emit(current_order)
	if sync_enabled and _multiplayer_active():
		_rpc_order_changed.rpc(current_order)
	return true


func get_order() -> int:
	return current_order


static func order_name(order: int) -> String:
	match order:
		Order.FOLLOW:
			return "FOLLOW"
		Order.HOLD:
			return "HOLD"
		Order.REVIVE:
			return "REVIVE"
		Order.ATTACK:
			return "ATTACK"
	return "?"


## Dinero propio del companion, separado del jugador.
## Solo el host lo mueve en co-op; el cliente no puede inflarlo.
func earn_money(amount: int) -> bool:
	if amount <= 0 or not _is_host_or_offline():
		return false
	companion_money += amount
	money_changed.emit(companion_money)
	return true


func spend_money(amount: int) -> bool:
	if amount <= 0 or amount > companion_money:
		return false
	if not _is_host_or_offline():
		return false
	companion_money -= amount
	money_changed.emit(companion_money)
	return true


func _multiplayer_active() -> bool:
	if not is_inside_tree() or multiplayer == null:
		return false
	var peer := multiplayer.multiplayer_peer
	if peer == null:
		return false
	return peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func _is_host_or_offline() -> bool:
	# Solitario / sin peer: se puede probar la orden.
	# Co-op activo: solo el servidor emite. Cliente = ignorado.
	if not _multiplayer_active():
		return true
	return multiplayer.is_server()


## Recepción de la orden del host. "authority" = solo la
## autoridad del nodo (por defecto el host, peer 1) puede
## llamarlo en remoto. No se usa hasta sync_enabled = true.
@rpc("authority", "call_remote", "reliable")
func _rpc_order_changed(order: int) -> void:
	if order < Order.FOLLOW or order > Order.ATTACK:
		return
	if order == current_order:
		return
	current_order = order
	order_changed.emit(current_order)
