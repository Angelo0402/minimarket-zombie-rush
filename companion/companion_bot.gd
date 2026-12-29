class_name CompanionBot
extends Node3D

## Companion Minimarket PRUEBA. Node3D aditivo, no toca main.gd.
##
## Asume (defensivo, sin asumir main.gd):
## - Jugador/zombies estan en grupos comunes (ver constantes abajo).
## - Son Node3D. Vida opcional: is_alive(), alive, dead, health o hp.
##   Sin dato de vida se asume vivo.
## - Caido opcional: is_downed(), downed, down, is_down o health <= 0,
##   en grupo de caidos o en grupo de jugador.
## - Dano opcional: take_damage(n), apply_damage(n), damage(n),
##   hurt(n) o hit(n). Sin metodo: solo marca meta y log, sin kill.
## - HOLD no dispara: solo mira. Disparo solo en ATTACK.
## - Revive opcional al completar: revive(), on_revived(),
##   complete_revive() o set_downed(false). Sin metodo: solo senal.
## - Suelo plano: se mueve en XZ, conserva Y. Sin colision ni navmesh.
## No spawnea zombies. No toca rondas, tabla, perros ni boss.

signal order_changed(order_name: String)
signal shot_fired(target: Node3D)
signal revive_completed(target: Node3D)
signal kill_registered(wallet: int, kills: int)

const BrainScript := preload("res://companion/companion_brain.gd")

const PLAYER_GROUPS := ["player", "players", "local_player", "operator", "operators"]
const ZOMBIE_GROUPS := ["zombies", "zombie", "enemies", "enemy"]
const DOWNED_GROUPS := ["downed_players", "downed", "players_downed", "companions_downed"]
const DAMAGE_METHODS := ["take_damage", "apply_damage", "damage", "hurt", "hit"]
const REVIVE_METHODS := ["revive", "on_revived", "complete_revive"]

@export var move_speed: float = 4.2
@export var fire_cooldown: float = 0.45
@export var shot_damage: float = 34.0
@export var debug_log: bool = false

# Sin tipo a proposito: llamadas dinamicas al brain sin depender
# del cache global de clases.
var brain = BrainScript.new()
var hold_position: Vector3 = Vector3.ZERO
var _has_hold_position: bool = false
var _fire_timer: float = 0.0
var _revive_target: Node3D = null


func _ready() -> void:
	add_to_group("companions")
	add_to_group("companion")
	hold_position = global_position
	_has_hold_position = true


# --- Ordenes (para HUD o quien integre) ---

func set_order(new_order: int) -> void:
	brain.set_order(new_order)
	if brain.order == brain.Order.HOLD:
		# HOLD cubre la posicion actual al recibir la orden.
		hold_position = global_position
		_has_hold_position = true
	if brain.order != brain.Order.REVIVE:
		_revive_target = null
	order_changed.emit(brain.order_name())


func order_follow() -> void:
	set_order(brain.Order.FOLLOW)


func order_hold() -> void:
	set_order(brain.Order.HOLD)


func order_revive() -> void:
	set_order(brain.Order.REVIVE)


func order_attack() -> void:
	set_order(brain.Order.ATTACK)


func get_wallet() -> int:
	return brain.wallet


func get_kills() -> int:
	return brain.kills


# --- Loop ---

func _physics_process(delta: float) -> void:
	_fire_timer = maxf(_fire_timer - delta, 0.0)
	match brain.order:
		brain.Order.FOLLOW:
			_do_follow(delta)
		brain.Order.HOLD:
			_do_hold(delta)
		brain.Order.REVIVE:
			_do_revive(delta)
		brain.Order.ATTACK:
			_do_attack(delta)


func _do_follow(delta: float) -> void:
	var player := _find_player()
	if player == null:
		return
	var direction: Vector3 = brain.follow_direction(global_position, player.global_position)
	if direction != Vector3.ZERO:
		_move(direction, delta)
	else:
		_face(player.global_position, delta)


func _do_hold(delta: float) -> void:
	if not _has_hold_position:
		hold_position = global_position
		_has_hold_position = true
	# No se mueve de su puesto y NO dispara en HOLD (balance Dot).
	# Solo cubre mirando al zombie valido mas cercano.
	var target := _pick_zombie()
	if target != null:
		_face(target.global_position, delta)


func _do_revive(delta: float) -> void:
	var target := _find_downed()
	if target == null:
		# Nadie caido: reset y vuelve a seguir.
		brain.reset_revive()
		_revive_target = null
		set_order(brain.Order.FOLLOW)
		return
	if target != _revive_target:
		# Cambiar de objetivo interrumpe el sostenido.
		brain.reset_revive()
		_revive_target = target
	var distance := _flat_distance(target.global_position)
	if distance > brain.REVIVE_RANGE:
		# Lejos: el brain resetea el progreso y el bot se acerca.
		brain.tick_revive(delta, distance, true)
		_move_toward(target.global_position, delta)
		return
	_face(target.global_position, delta)
	if brain.tick_revive(delta, distance, _is_downed(target)):
		_finish_revive(target)


func _do_attack(delta: float) -> void:
	var target := _pick_zombie()
	if target != null:
		# Valido: vivo y a 18 m o menos (lo decide el brain).
		_face(target.global_position, delta)
		_try_shoot(target)
		return
	# Sin valido en rango: se acerca al zombie vivo mas cercano.
	# No dispara hasta entrar en rango valido.
	var nearest := _nearest_zombie_any_range()
	if nearest != null:
		_move_toward(nearest.global_position, delta)


# --- Disparo ---

func _try_shoot(target: Node3D) -> void:
	if _fire_timer > 0.0 or not _is_alive(target):
		return
	_fire_timer = fire_cooldown
	shot_fired.emit(target)
	for method_name in DAMAGE_METHODS:
		if target.has_method(method_name):
			target.call(method_name, shot_damage)
			if not _is_alive(target) or target.is_queued_for_deletion():
				# Kill propio: wallet propio y contador propio.
				brain.register_kill()
				kill_registered.emit(brain.wallet, brain.kills)
			return
	# Sin metodo de dano: solo marca y log. Sin kill, sin dinero.
	target.set_meta("companion_last_shot_msec", Time.get_ticks_msec())
	if debug_log:
		print("[Companion PRUEBA] disparo sin metodo de dano: ", target.name)


func _finish_revive(target: Node3D) -> void:
	_revive_target = null
	# El brain ya volvio a FOLLOW al completar.
	order_changed.emit(brain.order_name())
	for method_name in REVIVE_METHODS:
		if target.has_method(method_name):
			target.call(method_name)
			revive_completed.emit(target)
			return
	if target.has_method("set_downed"):
		target.call("set_downed", false)
	revive_completed.emit(target)
	if debug_log:
		print("[Companion PRUEBA] revive completo: ", target.name)


# --- Busqueda defensiva por grupos ---

func _nodes_in_groups(groups: Array) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var seen := {}
	for group_name in groups:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == self or not (node is Node3D):
				continue
			if seen.has(node.get_instance_id()) or node.is_queued_for_deletion():
				continue
			seen[node.get_instance_id()] = true
			found.append(node)
	return found


func _find_player() -> Node3D:
	var best: Node3D = null
	var best_distance: float = INF
	for node in _nodes_in_groups(PLAYER_GROUPS):
		if _is_downed(node):
			continue
		var distance := _flat_distance(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


func _find_downed() -> Node3D:
	var candidates := _nodes_in_groups(DOWNED_GROUPS)
	for node in _nodes_in_groups(PLAYER_GROUPS):
		if node not in candidates:
			candidates.append(node)
	var best: Node3D = null
	var best_distance: float = INF
	for node in candidates:
		if not _is_downed(node):
			continue
		var distance := _flat_distance(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


func _pick_zombie() -> Node3D:
	var picked: Variant = brain.pick_attack_target(global_position, _nodes_in_groups(ZOMBIE_GROUPS))
	return picked as Node3D


func _nearest_zombie_any_range() -> Node3D:
	var best: Node3D = null
	var best_distance: float = INF
	for node in _nodes_in_groups(ZOMBIE_GROUPS):
		if not _is_alive(node):
			continue
		var distance := _flat_distance(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best


# --- Estado defensivo ---

func _is_alive(node: Node3D) -> bool:
	if node.has_method("is_alive"):
		return bool(node.call("is_alive"))
	if "alive" in node:
		return bool(node.get("alive"))
	if "dead" in node:
		return not bool(node.get("dead"))
	if "health" in node:
		return float(node.get("health")) > 0.0
	if "hp" in node:
		return float(node.get("hp")) > 0.0
	return true


func _is_downed(node: Node3D) -> bool:
	if node.has_method("is_downed"):
		return bool(node.call("is_downed"))
	if "downed" in node:
		return bool(node.get("downed"))
	if "is_down" in node:
		return bool(node.get("is_down"))
	if "down" in node:
		return bool(node.get("down"))
	if "health" in node:
		return float(node.get("health")) <= 0.0
	if "hp" in node:
		return float(node.get("hp")) <= 0.0
	return false


# --- Movimiento simple (XZ, sin colision ni navmesh) ---

func _flat_distance(to_position: Vector3) -> float:
	var offset := to_position - global_position
	offset.y = 0.0
	return offset.length()


func _move_toward(to_position: Vector3, delta: float) -> void:
	var offset := to_position - global_position
	offset.y = 0.0
	if offset.length() < 0.05:
		return
	_move(offset.normalized(), delta)


func _move(direction: Vector3, delta: float) -> void:
	global_position += direction * move_speed * delta
	_face(global_position + direction, delta)


func _face(to_position: Vector3, _delta: float) -> void:
	var flat := Vector3(to_position.x, global_position.y, to_position.z)
	if flat.distance_squared_to(global_position) < 0.0001:
		return
	look_at(flat, Vector3.UP)
