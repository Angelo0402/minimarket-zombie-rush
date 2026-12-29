class_name CompanionPerf
extends RefCounted

## PRUEBA — Optimización 60 fps del companion.
## Solo constantes y throttling. No mueve, no ataca, no dibuja.
## Uso: var ticks := perf.advance(delta); if ticks & CompanionPerf.TICK_BRAIN: ...
##
## Reglas del loop caliente:
## - Nada de get_nodes_in_group(), sort(), Dictionary, lambdas ni strings por tick.
##   La lista de zombies se cachea fuera y se refresca solo al cambiar la ronda.
## - Distancias al cuadrado. sqrt solo para el objetivo ya elegido, si hace falta.
## - Un solo pase para el zombie más cercano. Sin ordenar candidatos.
## - Panel: se formatea texto solo con TICK_PANEL (hubo cambio real).
## - Path: máximo 2 repaths/s y solo si el destino se movió de verdad.

# --- Frecuencias (Hz) e intervalos (s) ---
const BRAIN_HZ := 10.0
const BRAIN_INTERVAL := 0.1 # 1.0 / BRAIN_HZ
const TARGET_SCAN_HZ := 4.0
const TARGET_SCAN_INTERVAL := 0.25 # 1.0 / TARGET_SCAN_HZ
const PANEL_CHECK_HZ := 5.0
const PANEL_CHECK_INTERVAL := 0.2 # 1.0 / PANEL_CHECK_HZ
const PATH_HZ := 2.0
const PATH_INTERVAL := 0.5 # 1.0 / PATH_HZ

# --- Bits que devuelve advance(). Entero, cero allocations. ---
const TICK_NONE := 0
const TICK_BRAIN := 1
const TICK_SCAN := 2
const TICK_PANEL := 4
const TICK_PATH := 8

# --- Presupuesto por frame a 60 fps (ms). Meta, no medición. ---
const FRAME_BUDGET_MS := 16.67
const COMPANION_AVG_BUDGET_MS := 0.30 # promedio por frame, todo el companion
const BRAIN_TICK_BUDGET_MS := 0.35 # solo el frame donde corre el brain
const SCAN_TICK_BUDGET_MS := 0.25 # solo el frame donde corre el scan
const PANEL_TICK_BUDGET_MS := 0.10 # solo si cambió algo visible
const PATH_REQUEST_BUDGET_MS := 0.05 # pedir path; el solve de navegación va aparte

# --- Scan de zombies: troceado, sin barrer el mundo entero de golpe ---
const SCAN_CHUNK := 24 # candidatos por tick de scan (24 x 4 Hz = 96/s)
const MAX_SCAN_CANDIDATES := 64 # techo duro; más que eso se ignora este barrido
const TARGET_RANGE_M := 30.0
const TARGET_RANGE_SQ := 900.0 # TARGET_RANGE_M al cuadrado

# --- Pathing ---
const REPATH_MIN_DIST_SQ := 2.25 # 1.5 m al cuadrado; menos que eso, no repath

# Acumuladores. Arrancan desfasados: brain, scan y panel no caen
# en el mismo frame y no se suma el pico de los tres.
var _brain_accum := 0.0
var _scan_accum := 0.07
var _panel_accum := 0.13
var _path_accum := PATH_INTERVAL # primer path pedido sale sin esperar
var _path_pending := false
var _panel_dirty := true

# Caché del panel en enteros. Comparar enteros no alloca; formatear sí.
var _panel_state := -1
var _panel_hp_bucket := -1
var _panel_ammo := -1

# Barrido troceado: rango [scan_start, scan_end) del tick actual.
var scan_start := 0
var scan_end := 0
var _scan_cursor := 0

# Buffer reusable de candidatos. Se dimensiona una vez en _init().
# Quien lo use escribe por índice; nunca append() en el loop caliente.
var _candidates: Array = []

# Últimos tiempos medidos (usec). Los llena quien integra, si quiere medir.
var last_brain_usec := 0
var last_scan_usec := 0
var worst_tick_usec := 0

var _tick_start_usec := 0


func _init() -> void:
	_candidates.resize(MAX_SCAN_CANDIDATES)


func reset() -> void:
	_brain_accum = 0.0
	_scan_accum = 0.07
	_panel_accum = 0.13
	_path_accum = PATH_INTERVAL
	_path_pending = false
	_panel_dirty = true
	_panel_state = -1
	_panel_hp_bucket = -1
	_panel_ammo = -1
	scan_start = 0
	scan_end = 0
	_scan_cursor = 0
	last_brain_usec = 0
	last_scan_usec = 0
	worst_tick_usec = 0


## Avanza los relojes y devuelve qué toca correr este frame (bits TICK_*).
## Si el frame viene tarde, el atraso se descarta: nunca hay ráfaga de
## ticks para "ponerse al día". Eso protege el frame siguiente.
func advance(delta: float) -> int:
	var ticks := TICK_NONE

	_brain_accum += delta
	if _brain_accum >= BRAIN_INTERVAL:
		_brain_accum -= BRAIN_INTERVAL
		if _brain_accum >= BRAIN_INTERVAL:
			_brain_accum = 0.0
		ticks |= TICK_BRAIN

	_scan_accum += delta
	if _scan_accum >= TARGET_SCAN_INTERVAL:
		_scan_accum -= TARGET_SCAN_INTERVAL
		if _scan_accum >= TARGET_SCAN_INTERVAL:
			_scan_accum = 0.0
		ticks |= TICK_SCAN

	_panel_accum += delta
	if _panel_dirty and _panel_accum >= PANEL_CHECK_INTERVAL:
		_panel_accum = 0.0
		_panel_dirty = false
		ticks |= TICK_PANEL

	_path_accum += delta
	if _path_pending and _path_accum >= PATH_INTERVAL:
		_path_accum = 0.0
		_path_pending = false
		ticks |= TICK_PATH

	return ticks


## Pide un repath. Sale como TICK_PATH cuando el throttle lo permita.
func request_path() -> void:
	_path_pending = true


## ¿Vale la pena repathear? Solo si el destino se movió >= 1.5 m.
static func should_repath(last_target: Vector3, new_target: Vector3) -> bool:
	return last_target.distance_squared_to(new_target) >= REPATH_MIN_DIST_SQ


## Distancia al cuadrado, sin sqrt. Para comparar y filtrar por rango.
static func dist_sq(a: Vector3, b: Vector3) -> float:
	return a.distance_squared_to(b)


static func in_target_range(a: Vector3, b: Vector3) -> bool:
	return a.distance_squared_to(b) <= TARGET_RANGE_SQ


## Prepara el próximo trozo del barrido sobre una lista cacheada de
## `total` zombies. Deja el rango en scan_start/scan_end.
## Devuelve true cuando este trozo cierra el barrido completo.
## Con 64 zombies: 3 ticks de scan = barrido completo cada ~0.75 s,
## y el objetivo actual se revalida aparte en el brain (10 Hz).
func begin_scan_chunk(total: int) -> bool:
	var capped := mini(total, MAX_SCAN_CANDIDATES)
	if capped <= 0:
		scan_start = 0
		scan_end = 0
		_scan_cursor = 0
		return true
	if _scan_cursor >= capped:
		_scan_cursor = 0
	scan_start = _scan_cursor
	scan_end = mini(_scan_cursor + SCAN_CHUNK, capped)
	_scan_cursor = scan_end
	if _scan_cursor >= capped:
		_scan_cursor = 0
		return true
	return false


## Buffer reusable ya dimensionado. Escribir por índice, no append().
func candidate_buffer() -> Array:
	return _candidates


## Marca el panel sucio a mano (ej. apareció/desapareció el companion).
func mark_panel_dirty() -> void:
	_panel_dirty = true


## Compara el estado visible del panel contra la caché.
## Si algo cambió, marca sucio y devuelve true. Sin strings.
## hp_bucket: vida en pasos gruesos (ej. int(hp / 5)), no el float crudo,
## para no redibujar el panel por cada punto de daño.
func panel_value_changed(state: int, hp_bucket: int, ammo: int) -> bool:
	if state == _panel_state and hp_bucket == _panel_hp_bucket and ammo == _panel_ammo:
		return false
	_panel_state = state
	_panel_hp_bucket = hp_bucket
	_panel_ammo = ammo
	_panel_dirty = true
	return true


## Medición opcional de un tick, para el profiler en teléfono.
## begin_tick() antes del trabajo, end_tick() después.
## Devuelve los usec del tick y guarda el peor visto.
func begin_tick() -> void:
	_tick_start_usec = Time.get_ticks_usec()


func end_tick() -> int:
	var used := Time.get_ticks_usec() - _tick_start_usec
	if used > worst_tick_usec:
		worst_tick_usec = used
	return used


## ¿Este tick se pasó de su presupuesto? limit_ms sale de las constantes.
static func over_budget(used_usec: int, limit_ms: float) -> bool:
	return float(used_usec) > limit_ms * 1000.0
