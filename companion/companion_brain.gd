class_name CompanionBrain
extends RefCounted

## Companion Minimarket PRUEBA. Logica pura, sin escena ni main.gd.
## Testeable sola: posiciones y distancias entran como datos.

enum Order { FOLLOW, HOLD, REVIVE, ATTACK }

const FOLLOW_STOP_DISTANCE: float = 2.2
const REVIVE_DURATION: float = 4.0
const REVIVE_RANGE: float = 2.0
const ATTACK_RANGE: float = 18.0
# PRUEBA: premio por kill propio. Ajustable al integrar balance.
const DEFAULT_KILL_REWARD: int = 60

var order: int = Order.FOLLOW
# Dinero propio: wallet separado del jugador. Solo sube con kill propio.
var wallet: int = 0
var kills: int = 0
var revive_progress: float = 0.0


func set_order(new_order: int) -> void:
	if new_order < Order.FOLLOW or new_order > Order.ATTACK:
		return
	if new_order != order:
		# Cambiar de orden interrumpe el revive.
		reset_revive()
	order = new_order


func order_name() -> String:
	match order:
		Order.FOLLOW:
			return "FOLLOW"
		Order.HOLD:
			return "HOLD"
		Order.REVIVE:
			return "REVIVE"
		Order.ATTACK:
			return "ATTACK"
	return "FOLLOW"


# --- FOLLOW ---

func should_follow(distance_to_player: float) -> bool:
	return order == Order.FOLLOW and distance_to_player > FOLLOW_STOP_DISTANCE


## Direccion plana hacia el jugador. Cero si ya esta a 2.2 m o menos.
func follow_direction(from_position: Vector3, player_position: Vector3) -> Vector3:
	if order != Order.FOLLOW:
		return Vector3.ZERO
	var offset := player_position - from_position
	offset.y = 0.0
	if offset.length() <= FOLLOW_STOP_DISTANCE:
		return Vector3.ZERO
	return offset.normalized()


# --- REVIVE ---

func reset_revive() -> void:
	revive_progress = 0.0


func revive_fraction() -> float:
	return clampf(revive_progress / REVIVE_DURATION, 0.0, 1.0)


## Sostiene el revive. Devuelve true solo al completar 4.0 s seguidos.
## Reset si: otra orden, objetivo ya no caido, interrupcion, o se aleja.
## Nunca instantaneo: sin tiempo acumulado no completa.
func tick_revive(delta: float, distance_to_target: float, target_down: bool, interrupted: bool = false) -> bool:
	if order != Order.REVIVE or not target_down or interrupted:
		reset_revive()
		return false
	if distance_to_target > REVIVE_RANGE:
		reset_revive()
		return false
	if delta <= 0.0:
		return false
	revive_progress += delta
	if revive_progress >= REVIVE_DURATION:
		reset_revive()
		order = Order.FOLLOW
		return true
	return false


# --- ATTACK ---

func is_valid_attack_target(alive: bool, distance: float) -> bool:
	return alive and distance <= ATTACK_RANGE


## Objetivo valido mas cercano: vivo y a 18 m o menos. Null si ninguno.
## Candidatos: Dictionary {position: Vector3, alive: bool} u objetos
## con global_position y alive/dead/health/hp/is_alive() si existen.
## health/hp manda: > 0 vivo aunque max_health/max_hp sea 0 o falte.
## Sin dato de vida se asume vivo (documentado, defensivo).
func pick_attack_target(from_position: Vector3, candidates: Array) -> Variant:
	var best: Variant = null
	var best_distance: float = INF
	for candidate in candidates:
		var pos: Variant = _candidate_position(candidate)
		if pos == null:
			continue
		var offset: Vector3 = pos - from_position
		offset.y = 0.0
		var distance := offset.length()
		if not is_valid_attack_target(_candidate_alive(candidate), distance):
			continue
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _candidate_position(candidate: Variant) -> Variant:
	if candidate is Dictionary:
		var pos: Variant = candidate.get("position", null)
		return pos if pos is Vector3 else null
	if candidate is Node3D:
		return candidate.global_position
	if candidate is Object and "global_position" in candidate:
		var pos: Variant = candidate.get("global_position")
		return pos if pos is Vector3 else null
	return null


func _candidate_alive(candidate: Variant) -> bool:
	if candidate is Dictionary:
		if candidate.has("alive"):
			return bool(candidate["alive"])
		if candidate.has("dead"):
			return not bool(candidate["dead"])
		if candidate.has("health"):
			return float(candidate["health"]) > 0.0
		if candidate.has("hp"):
			return float(candidate["hp"]) > 0.0
		return true
	if candidate is Object:
		if candidate.has_method("is_alive"):
			return bool(candidate.call("is_alive"))
		if "alive" in candidate:
			return bool(candidate.get("alive"))
		if "dead" in candidate:
			return not bool(candidate.get("dead"))
		if "health" in candidate:
			return float(candidate.get("health")) > 0.0
		if "hp" in candidate:
			return float(candidate.get("hp")) > 0.0
	return true


# --- Dinero propio y kills ---

## Solo el bot llama esto, y solo cuando su disparo mato al zombie.
func register_kill(reward: int = DEFAULT_KILL_REWARD) -> int:
	kills += 1
	wallet += maxi(reward, 0)
	return wallet


func add_money(amount: int) -> int:
	wallet = maxi(wallet + amount, 0)
	return wallet


## Gasta del wallet propio. False si no alcanza; nunca queda negativo.
func spend(amount: int) -> bool:
	if amount < 0 or wallet < amount:
		return false
	wallet -= amount
	return true


func snapshot() -> Dictionary:
	return {
		"order": order_name(),
		"wallet": wallet,
		"kills": kills,
		"revive_fraction": revive_fraction(),
	}
