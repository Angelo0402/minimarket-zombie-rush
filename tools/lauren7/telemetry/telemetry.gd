extends Node
## Telemetría de sesión Minimarket (Feel/Sonido, nota Lauren 3).
##
## Autoload LaurenTelemetry registrado en project.godot (ok Angelo 2026-12-29).
## Sin registrar también sirve: instanciar este Node y llamar la API.
##
## Log: una sesión = un JSONL en user://telemetry/session_<unix>_<rand>.jsonl
## Un evento por línea. Tipos: session_start, session_end, kill, death,
## purchase (greed choice), money_earned, round_end, phase_end.
## Todo defensivo: valores inválidos se sanean, un fallo de disco nunca
## tumba el juego (se cuenta en dropped_events y se sigue).

const LOG_DIR := "user://telemetry"
const SCHEMA := 1
const GREED_KINDS: Array[String] = ["mystery_box", "door", "perk"]
const KNOWN_KINDS: Array[String] = ["mystery_box", "door", "perk", "weapon", "ammo", "trap", "other"]
const MAX_TEXT := 96

var _file: FileAccess = null
var _session_path := ""
var _session_started_msec := 0
var _round_started_msec := 0
var _phase_started_msec := 0
var _current_round := 0
var _current_phase := ""
var _round_stats: Dictionary = {}
var _totals: Dictionary = {}
var dropped_events := 0


func _ready() -> void:
	# No auto-arranca sesión: el dueño decide cuándo (menú -> partida).
	set_process(false)


func _exit_tree() -> void:
	if _file != null:
		end_session("exit_tree")


# ---------------------------------------------------------------- sesión

func start_session(meta: Dictionary = {}) -> String:
	if _file != null:
		end_session("restart")
	_totals = _empty_stats()
	_round_stats = _empty_stats()
	_current_round = 0
	_current_phase = ""
	_session_started_msec = Time.get_ticks_msec()
	_round_started_msec = _session_started_msec
	_phase_started_msec = _session_started_msec
	dropped_events = 0

	var err := DirAccess.make_dir_recursive_absolute(LOG_DIR)
	if err != OK and not DirAccess.dir_exists_absolute(LOG_DIR):
		dropped_events += 1
		return ""
	var stamp := int(Time.get_unix_time_from_system())
	_session_path = "%s/session_%d_%04d.jsonl" % [LOG_DIR, stamp, randi() % 10000]
	_file = FileAccess.open(_session_path, FileAccess.WRITE)
	if _file == null:
		dropped_events += 1
		_session_path = ""
		return ""
	_write({"type": "session_start", "meta": _sanitize(meta)})
	return _session_path


func end_session(reason: String = "quit") -> void:
	if _file == null:
		return
	_write({
		"type": "session_end",
		"reason": _clean(reason),
		"duration_sec": _elapsed_sec(_session_started_msec),
		"totals": _totals.duplicate(true),
		"dropped_events": dropped_events,
	})
	_file.flush()
	_file.close()
	_file = null


func get_session_path() -> String:
	return _session_path


func get_totals() -> Dictionary:
	return _totals.duplicate(true)


func is_recording() -> bool:
	return _file != null


# ---------------------------------------------------------------- ronda/fase

## Llamar al entrar a una ronda (y opcionalmente cambiar de fase).
func set_round(round_number: int, phase: String = "combat") -> void:
	_current_round = maxi(0, round_number)
	_round_started_msec = Time.get_ticks_msec()
	_round_stats = _empty_stats()
	set_phase(phase)


func set_phase(phase: String) -> void:
	_current_phase = _clean(phase)
	if _current_phase == "":
		_current_phase = "combat"
	_phase_started_msec = Time.get_ticks_msec()


## Cierra la fase actual y emite su duración. Devuelve segundos.
func record_phase_end(phase: String = "", duration_sec: float = -1.0) -> float:
	var name := _clean(phase) if _clean(phase) != "" else _current_phase
	var dur := duration_sec if duration_sec >= 0.0 else _elapsed_sec(_phase_started_msec)
	dur = maxf(0.0, dur)
	_ensure_session()
	_write({
		"type": "phase_end", "round": _current_round, "phase": name,
		"duration_sec": snappedf(dur, 0.001),
	})
	_phase_started_msec = Time.get_ticks_msec()
	return dur


## Cierra la ronda: duración + resumen (kills/muertes/dinero/compras).
## duration_sec < 0 = medir desde set_round(). round_number < 0 = ronda actual.
func record_round_end(round_number: int = -1, duration_sec: float = -1.0, phase: String = "") -> void:
	_ensure_session()
	var r := round_number if round_number >= 0 else _current_round
	var dur := duration_sec if duration_sec >= 0.0 else _elapsed_sec(_round_started_msec)
	var stats := _round_stats.duplicate(true)
	_write({
		"type": "round_end",
		"round": r,
		"phase": _clean(phase) if _clean(phase) != "" else _current_phase,
		"duration_sec": snappedf(maxf(0.0, dur), 0.001),
		"kills": int(stats.get("kills", 0)),
		"deaths": int(stats.get("deaths", 0)),
		"money_earned": int(stats.get("money_earned", 0)),
		"money_spent": int(stats.get("money_spent", 0)),
		"purchases": int(stats.get("purchases", 0)),
		"greed_choices": (stats.get("greed_choices", {}) as Dictionary).duplicate(true),
	})
	_round_stats = _empty_stats()
	_round_started_msec = Time.get_ticks_msec()


# ---------------------------------------------------------------- eventos

func record_kill(enemy_type: String = "zombie", money_earned: int = 0, extra: Dictionary = {}) -> void:
	_ensure_session()
	var money := maxi(0, money_earned)
	_bump("kills", 1)
	if money > 0:
		_bump("money_earned", money)
	_write({
		"type": "kill", "round": _current_round, "phase": _current_phase,
		"enemy": _clean(enemy_type) if _clean(enemy_type) != "" else "zombie",
		"money_earned": money, "extra": _sanitize(extra),
	})


func record_death(cause: String = "", extra: Dictionary = {}) -> void:
	_ensure_session()
	_bump("deaths", 1)
	_write({
		"type": "death", "round": _current_round, "phase": _current_phase,
		"cause": _clean(cause), "extra": _sanitize(extra),
	})


## Greed choice: mystery_box / door / perk (también weapon/ammo/trap/other).
## kind desconocido -> "other", nunca crashea.
func record_purchase(kind: String, item_id: String = "", cost: int = 0, extra: Dictionary = {}) -> void:
	_ensure_session()
	var k := _clean(kind).to_lower()
	if k not in KNOWN_KINDS:
		k = "other"
	var spent := maxi(0, cost)
	_bump("purchases", 1)
	if spent > 0:
		_bump("money_spent", spent)
	if k in GREED_KINDS:
		for stats in [_round_stats, _totals]:
			var greed: Dictionary = stats.get("greed_choices", {})
			greed[k] = int(greed.get(k, 0)) + 1
			stats["greed_choices"] = greed
	_write({
		"type": "purchase", "round": _current_round, "phase": _current_phase,
		"kind": k, "item": _clean(item_id), "cost": spent,
		"money_spent": spent, "greed": k in GREED_KINDS,
		"extra": _sanitize(extra),
	})


## Alias explícito para las tres compras de codicia.
func record_greed_choice(kind: String, item_id: String = "", cost: int = 0) -> void:
	record_purchase(kind, item_id, cost)


func record_money_earned(amount: int, source: String = "") -> void:
	_ensure_session()
	var money := maxi(0, amount)
	if money == 0:
		return
	_bump("money_earned", money)
	_write({
		"type": "money_earned", "round": _current_round, "phase": _current_phase,
		"amount": money, "source": _clean(source),
	})


# ---------------------------------------------------------------- interno

func _empty_stats() -> Dictionary:
	return {
		"kills": 0, "deaths": 0, "money_earned": 0, "money_spent": 0,
		"purchases": 0, "greed_choices": {},
	}


func _bump(key: String, amount: int) -> void:
	_round_stats[key] = int(_round_stats.get(key, 0)) + amount
	_totals[key] = int(_totals.get(key, 0)) + amount


func _ensure_session() -> void:
	if _file == null:
		start_session({"auto": true})


func _elapsed_sec(from_msec: int) -> float:
	if from_msec <= 0:
		return 0.0
	return maxf(0.0, float(Time.get_ticks_msec() - from_msec) / 1000.0)


func _clean(value: Variant) -> String:
	if value == null:
		return ""
	return str(value).strip_edges().substr(0, MAX_TEXT)


## Solo tipos JSON-seguros, profundidad y tamaño acotados.
func _sanitize(value: Variant, depth: int = 0) -> Variant:
	if depth > 3:
		return null
	match typeof(value):
		TYPE_DICTIONARY:
			var out := {}
			var count := 0
			for key in (value as Dictionary).keys():
				if count >= 24:
					break
				out[_clean(key)] = _sanitize((value as Dictionary)[key], depth + 1)
				count += 1
			return out
		TYPE_ARRAY:
			var out: Array = []
			for item in (value as Array).slice(0, 24):
				out.append(_sanitize(item, depth + 1))
			return out
		TYPE_STRING, TYPE_STRING_NAME:
			return _clean(value)
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
			return value
		_:
			return _clean(value) if value != null else null


func _write(event: Dictionary) -> void:
	if _file == null:
		dropped_events += 1
		return
	event["v"] = SCHEMA
	event["ts"] = Time.get_unix_time_from_system()
	event["t_sec"] = snappedf(_elapsed_sec(_session_started_msec), 0.001)
	var line := JSON.stringify(event)
	if line == "":
		dropped_events += 1
		return
	_file.store_line(line)
	_file.flush()  # crash-safe: cada evento queda en disco
