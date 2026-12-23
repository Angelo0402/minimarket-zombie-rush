extends RefCounted
## Isolated co-op session rules (PRUEBA, Angelo/Dot 2026-12-18).
## Host-authoritative seat/Ready/timer logic. No transport, no services:
## the lobby node feeds validated RPC intents in here. Solo untouched.
## Rules: 2-4 seats, Angelo 5 unique characters (no duplicates), 5 presets each,
## wardrobe before Ready (locked while Ready), all-connected Ready starts
## early at min 2, lobby 60s expiry starts with everyone present (min 2,
## never alone), then loading, then 60s map prep only after ALL loaded.

const MAX_SEATS := 4
const MIN_PLAYERS := 2
const PRESETS_PER_CHARACTER := 5
const LOBBY_SECONDS := 60.0
const PREP_SECONDS := 60.0
const LOADING_SECONDS := 30.0
# LAN discovery (same Wi-Fi): client broadcasts FIND, host replies with its
# game port. No code/IP typed by the player. Internet matchmaking is a
# separate block (Dot/Angelo 2026-12-22).
const DISCOVERY_MAGIC := "MINIMARKET_ZOMBIE_RUSH_LAN_V1"
const DISCOVERY_PORT := 24568
const GAME_PORT := 24567
# IDs only over the wire; art/presets are Dot's track. Same skeleton/stats.
const CHARACTERS: Array[String] = ["tactical", "rescue", "police", "medic", "military",
	"operator_sand", "operator_black", "operator_gray", "operator_olive", "operator_street"]

var lobby_seconds := LOBBY_SECONDS
var prep_seconds := PREP_SECONDS
var phase := "lobby" # lobby -> loading -> prep -> in_match
var lobby_left := LOBBY_SECONDS
var prep_left := PREP_SECONDS
var seats: Array = [] # {peer:int, character:String, preset:int, ready:bool, loaded:bool}
var start_reason := "" # "all_ready" | "lobby_timeout"
var abort_reason := "" # "host_left" | "not_enough_players" | "loading_timeout"
var loading_left := LOADING_SECONDS

func _init(p_lobby_seconds := LOBBY_SECONDS, p_prep_seconds := PREP_SECONDS) -> void:
	lobby_seconds = p_lobby_seconds
	prep_seconds = p_prep_seconds
	lobby_left = lobby_seconds
	prep_left = prep_seconds

static func valid_character(character: String) -> bool:
	return CHARACTERS.has(character)

static func valid_preset(preset: int) -> bool:
	return preset >= 0 and preset < PRESETS_PER_CHARACTER

static func discovery_request() -> PackedByteArray:
	return JSON.stringify({"magic": DISCOVERY_MAGIC, "kind": "find"}).to_utf8_buffer()

static func discovery_reply(port: int, seat_count: int, phase_name: String) -> PackedByteArray:
	return JSON.stringify({
		"magic": DISCOVERY_MAGIC, "kind": "host", "port": port,
		"seats": seat_count, "phase": phase_name,
	}).to_utf8_buffer()

## Returns {} for anything that is not a valid packet of ours. A host reply
## is only joinable while its lobby is open with a free seat.
static func parse_discovery(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty() or bytes.size() > 512:
		return {}
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	if String(data.get("magic", "")) != DISCOVERY_MAGIC:
		return {}
	var kind := String(data.get("kind", ""))
	if kind == "find":
		return {"kind": "find"}
	if kind != "host":
		return {}
	var port := int(data.get("port", 0))
	var seat_count := int(data.get("seats", -1))
	if port < 1024 or port > 65535 or seat_count < 0 or seat_count >= MAX_SEATS:
		return {}
	if String(data.get("phase", "")) != "lobby":
		return {}
	return {"kind": "host", "port": port, "seats": seat_count, "phase": "lobby"}

func seat_of(peer: int) -> Dictionary:
	for s in seats:
		if int(s["peer"]) == peer:
			return s
	return {}

func present_count() -> int:
	return seats.size()

func ready_count() -> int:
	var n := 0
	for s in seats:
		if bool(s["ready"]):
			n += 1
	return n

## Host validates every claim. Returns "" on success, else a reason code.
func join(peer: int, character: String, preset: int) -> String:
	if phase != "lobby":
		return "session_started"
	if not valid_character(character):
		return "bad_character"
	if not valid_preset(preset):
		return "bad_preset"
	if not seat_of(peer).is_empty():
		return "already_seated"
	if seats.size() >= MAX_SEATS:
		return "room_full"
	for s in seats:
		if String(s["character"]) == character:
			return "character_taken"
	seats.append({"peer": peer, "character": character, "preset": preset, "ready": false, "loaded": false})
	return ""

func leave(peer: int) -> void:
	for i in seats.size():
		if int(seats[i]["peer"]) == peer:
			seats.remove_at(i)
			break
	if phase == "loading":
		_resolve_loading()
	elif phase == "lobby":
		_maybe_start_early()

## Host gone: nobody starts, nobody hangs. Terminal for this session.
func host_left() -> void:
	if phase != "in_match":
		phase = "aborted"
		abort_reason = "host_left"

func _resolve_loading() -> void:
	if seats.size() < MIN_PLAYERS:
		phase = "aborted"
		abort_reason = "not_enough_players"
		return
	for s in seats:
		if not bool(s["loaded"]):
			return
	phase = "prep"
	prep_left = prep_seconds

## Wardrobe is before Ready: a Ready seat's look is locked for loading.
func set_look(peer: int, character: String, preset: int) -> String:
	if phase != "lobby":
		return "session_started"
	var s := seat_of(peer)
	if s.is_empty():
		return "not_seated"
	if bool(s["ready"]):
		return "locked_ready"
	if not valid_character(character):
		return "bad_character"
	if not valid_preset(preset):
		return "bad_preset"
	for other in seats:
		if int(other["peer"]) != peer and String(other["character"]) == character:
			return "character_taken"
	s["character"] = character
	s["preset"] = preset
	return ""

func set_ready(peer: int, ready: bool) -> String:
	if phase != "lobby":
		return "session_started"
	var s := seat_of(peer)
	if s.is_empty():
		return "not_seated"
	s["ready"] = ready
	_maybe_start_early()
	return ""

func _maybe_start_early() -> void:
	if phase == "lobby" and seats.size() >= MIN_PLAYERS and ready_count() == seats.size():
		_start_loading("all_ready")

func _start_loading(reason: String) -> void:
	phase = "loading"
	loading_left = LOADING_SECONDS
	start_reason = reason
	for s in seats:
		s["loaded"] = false

func mark_loaded(peer: int) -> String:
	if phase != "loading":
		return "not_loading"
	var s := seat_of(peer)
	if s.is_empty():
		return "not_seated"
	s["loaded"] = true
	_resolve_loading()
	return ""

## Host ticks timers. Lobby clock and prep clock are separate by design.
func tick(delta: float) -> void:
	if phase == "lobby":
		lobby_left = maxf(0.0, lobby_left - delta)
		if lobby_left <= 0.0:
			if seats.size() >= MIN_PLAYERS:
				_start_loading("lobby_timeout")
			else:
				# Never launch alone. Undefined by Angelo: reset the lobby
				# clock and keep waiting (noted in HANDOFF).
				lobby_left = lobby_seconds
	elif phase == "loading":
		loading_left = maxf(0.0, loading_left - delta)
		if loading_left <= 0.0:
			# Drop whoever never finished loading; start only if >=2 loaded.
			seats = seats.filter(func(s): return bool(s["loaded"]))
			if seats.size() >= MIN_PLAYERS:
				_resolve_loading()
			else:
				phase = "aborted"
				abort_reason = "loading_timeout"
	elif phase == "prep":
		prep_left = maxf(0.0, prep_left - delta)
		if prep_left <= 0.0:
			phase = "in_match"

## Match snapshot: character/preset IDs carry into the map and across zones.
func snapshot() -> Dictionary:
	return {
		"phase": phase,
		"start_reason": start_reason,
		"lobby_left": lobby_left,
		"prep_left": prep_left,
		"abort_reason": abort_reason,
		"loading_left": loading_left,
		"seats": seats.duplicate(true),
	}

func apply_snapshot(data: Dictionary) -> void:
	phase = String(data.get("phase", "lobby"))
	start_reason = String(data.get("start_reason", ""))
	lobby_left = float(data.get("lobby_left", lobby_seconds))
	prep_left = float(data.get("prep_left", prep_seconds))
	abort_reason = String(data.get("abort_reason", ""))
	loading_left = float(data.get("loading_left", LOADING_SECONDS))
	seats = (data.get("seats", []) as Array).duplicate(true)
