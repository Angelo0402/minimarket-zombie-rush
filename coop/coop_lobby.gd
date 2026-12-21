extends Node3D
## Isolated co-op lobby proof (PRUEBA). Own 3D room, no combat map/HUD.
## Local two-instance test only: WebSocket on localhost (UDP loopback blocked in VM), Find Match flow stubbed
## to a local directory entry (no code/IP typed by the player). Cross-WiFi
## matchmaking needs a service decision from Angelo — none deployed here.
## Run: godot --path . res://coop/coop_lobby.tscn -- --role=host --out=/tmp/host.json
##      godot --path . res://coop/coop_lobby.tscn -- --role=client --out=/tmp/client.json
##      godot --path . res://coop/coop_lobby.tscn -- --role=capture --out=/tmp/frames
const Session := preload("res://coop/coop_session.gd")
const Feedback := preload("res://coop/feedback_button.gd")
const Presets := preload("res://coop/character_presets.gd")
const NightFeel := preload("res://night_feel.gd")
var night_feel: CanvasLayer
var feedback: CanvasLayer
const PORT := 24567
const MAP_SCENE := "res://coop/coop_map.tscn"
const MATCH_SCENE := "res://main.tscn" # real district match (red HUD in main)
const COLORS := [Color(0.95, 0.45, 0.35), Color(0.35, 0.75, 0.95), Color(0.55, 0.9, 0.45), Color(0.95, 0.8, 0.3)]

var role := "capture"
var out_path := ""
var lobby_seconds := 60.0
var prep_seconds := 60.0
var session: RefCounted
var my_character := "hero_a"
var my_preset := 1
var elapsed := 0.0
var sent_join := false
var sent_ready := false
var sent_loaded := false
var finished := false
var title_label: Label
var status_label: Label
var slot_labels: Array = []
var slot_state_labels: Array = []
var timer_label: Label
var avatars: Array = []
var avatar_keys: Array = []
var look_label: Label
var lobby_time := 0.0
var map_loading := false
var map_ready_seen := false
var drop_mode := "" # "" | "client" | "host" (test driver)
var from_menu := false
var ready_button: Button
var find_button: Button
var host_button: Button
var back_button: Button
var wardrobe_buttons: Array = []
var menu_note := "" # player-facing lobby status override (menu flow)
var preview_avatar: Node3D
var preview_key := ""
var match_packed: PackedScene # main.tscn, threaded-loaded during loading gate
var match_started := false
var last_tick_msec := 0
var _refresh_clock := -1 # displayed lobby second at last _refresh (opt guard)
var _refresh_phase := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			role = arg.trim_prefix("--role=")
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--lobby-seconds="):
			lobby_seconds = float(arg.trim_prefix("--lobby-seconds="))
		elif arg.begins_with("--prep-seconds="):
			prep_seconds = float(arg.trim_prefix("--prep-seconds="))
		elif arg.begins_with("--drop="):
			drop_mode = arg.trim_prefix("--drop=")
	if get_tree().has_meta("coop_from_menu") and bool(get_tree().get_meta("coop_from_menu")):
		from_menu = true
		role = "menu" # player picks FIND MATCH or HOST; nothing auto-starts
		get_tree().remove_meta("coop_from_menu")
	var saved_look := Presets.load_look()
	if not saved_look.is_empty():
		my_character = String(saved_look["character"])
		my_preset = int(saved_look["preset"])
	session = Session.new(lobby_seconds, prep_seconds)
	_build_room()
	if role == "host":
		_start_host()
	elif role == "client":
		if my_character == "hero_a":
			my_character = "hero_b"
		_start_client()
	elif role == "menu":
		menu_note = "Choose FIND MATCH or HOST"
		if find_button != null:
			find_button.grab_focus()
	else:
		_capture()
	_refresh()

## Host this lobby. From the phone menu a failure returns to the choice
## buttons with a plain status; the test driver keeps its quit contract.
func _start_host() -> void:
	elapsed = 0.0
	role = "host"
	var join_reason: String = session.join(1, my_character, my_preset)
	if join_reason != "":
		_menu_failed("Could not host (%s) - try FIND MATCH" % join_reason)
		return
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(PORT)
	if err != OK:
		session.leave(1)
		if from_menu:
			_menu_failed("Could not host - try FIND MATCH or BACK")
		else:
			_finish({"ok": false, "error": "create_server %d" % err})
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	menu_note = "Hosting - waiting for players (%d/4)" % session.seats.size()
	_refresh()

## Find Match (local proof): directory returns the open session; the
## player never types a code or IP. Cross-WiFi still needs Angelo's
## service decision - none deployed, and the UI never pretends otherwise.
func _start_client() -> void:
	elapsed = 0.0
	role = "client"
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client("ws://127.0.0.1:%d" % PORT)
	if err != OK:
		if from_menu:
			_menu_failed("No match found - HOST instead, or BACK")
		else:
			_finish({"ok": false, "error": "create_client %d" % err})
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	menu_note = "Searching for a match..."
	_refresh()

func _on_connection_failed() -> void:
	print("COOP client connection_failed")
	if from_menu:
		_menu_failed("No match found - HOST instead, or BACK")

## Menu flow failure: back to FIND MATCH / HOST, fresh session, no quit,
## no stuck "searching" screen.
func _menu_failed(note: String) -> void:
	multiplayer.multiplayer_peer = null
	session = Session.new(lobby_seconds, prep_seconds)
	sent_join = false
	sent_ready = false
	sent_loaded = false
	map_loading = false
	match_packed = null
	match_started = false
	finished = false
	role = "menu"
	menu_note = note
	_refresh()
	if find_button != null:
		find_button.grab_focus()

func _leave_to_menu() -> void:
	if match_started:
		return # match entry already committed; no yank back to menu
	multiplayer.multiplayer_peer = null
	get_tree().remove_meta("coop_match")
	get_tree().change_scene_to_file("res://menu/title.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if from_menu and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave_to_menu()

func _on_peer_disconnected(peer_id: int) -> void:
	print("COOP host peer_disconnected id=", peer_id, " phase=", session.phase)
	session.leave(peer_id)
	_broadcast()

func _on_server_disconnected() -> void:
	print("COOP client server_disconnected phase=", session.phase)
	if from_menu:
		_menu_failed("Host left - FIND MATCH again, HOST, or BACK")
		return
	session.host_left()
	_finish({"ok": true, "role": role, "phase": session.phase,
		"abort_reason": session.abort_reason, "seats": session.seats})

## Loaded only when the staging map is instantiated + rendered AND the
## real match (main.tscn) is threaded-loaded, so prep can change scene
## with no second load hitch. No timer guess.
func _load_map_then_loaded() -> void:
	if map_loading:
		return
	map_loading = true
	if drop_mode == role:
		await get_tree().create_timer(0.3).timeout
		print("COOP ", role, " dropping during loading (test)")
		_finish({"ok": true, "role": role, "dropped": true, "phase": session.phase})
		return
	# Feel: fade + procedural sting over the load; Loaded still waits
	# only for map_ready below, the fade never gates the session.
	night_feel = NightFeel.new()
	add_child(night_feel)
	night_feel.fade_in_sting()
	var err := ResourceLoader.load_threaded_request(MAP_SCENE)
	if err != OK:
		_load_failed("load_threaded_request %d" % err)
		return
	while ResourceLoader.load_threaded_get_status(MAP_SCENE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed: PackedScene = ResourceLoader.load_threaded_get(MAP_SCENE)
	if packed == null:
		_load_failed("map packed null")
		return
	var map: Node = packed.instantiate()
	add_child(map)
	await map.map_ready
	err = ResourceLoader.load_threaded_request(MATCH_SCENE)
	if err != OK:
		_load_failed("match load_threaded_request %d" % err)
		return
	while ResourceLoader.load_threaded_get_status(MATCH_SCENE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	match_packed = ResourceLoader.load_threaded_get(MATCH_SCENE)
	if match_packed == null:
		_load_failed("match packed null")
		return
	if session.phase != "loading":
		return # aborted while loading; never mark loaded into a dead session
	map_ready_seen = true
	if is_instance_valid(night_feel):
		night_feel.fade_out()
	print("COOP ", role, " map_ready + match loaded -> Loaded")
	if role == "host":
		session.mark_loaded(1)
		_broadcast()
	else:
		rpc_id(1, "rpc_loaded")

func _load_failed(error: String) -> void:
	print("COOP ", role, " load failed: ", error)
	if from_menu:
		_menu_failed("Could not load the match - FIND MATCH, HOST, or BACK")
	else:
		_finish({"ok": false, "error": error})

## All Ready (or lobby timeout) -> loading -> prep: enter the REAL match
## automatically. The seat look is re-saved so main.gd wears exactly the
## host-validated character/preset, the snapshot rides in tree meta
## "coop_match", and multiplayer_peer is deliberately NOT nulled: the
## host stays host (and clients stay connected) across the scene change.
## Prep countdown / gameplay sync inside main is the next seat's work;
## this only guarantees entry with look + connection intact.
func _start_match() -> void:
	if match_started or not from_menu:
		return
	if session.phase != "prep" and session.phase != "in_match":
		return
	match_started = true
	finished = true # stop lobby timers/input; scene change is deferred
	if back_button != null:
		back_button.disabled = true
	var seat := _my_seat()
	var character := String(seat.get("character", my_character))
	var preset := int(seat.get("preset", my_preset))
	Presets.save_look(character, preset)
	get_tree().remove_meta("run_checkpoint")
	get_tree().remove_meta("play_intro")
	get_tree().set_meta("coop_match", {
		"role": role,
		"is_host": role == "host",
		"character": character,
		"preset": preset,
		"start_reason": session.start_reason,
		"seats": session.seats.duplicate(true),
	})
	menu_note = "MATCH STARTING - GOOD LUCK"
	_refresh()
	print("COOP ", role, " prep -> ", MATCH_SCENE, " look=", character, "/", preset,
		" seats=", session.seats.size())
	if role == "host":
		# Let the prep snapshot RPC flush to clients before this node
		# (the RPC target) is freed by the scene change.
		await get_tree().create_timer(0.25).timeout
		if multiplayer.multiplayer_peer == null:
			return
	var err := OK
	if match_packed != null:
		err = get_tree().change_scene_to_packed(match_packed)
	else:
		err = get_tree().change_scene_to_file(MATCH_SCENE)
	if err != OK:
		match_started = false
		finished = false
		if back_button != null:
			back_button.disabled = false
		menu_note = "Could not start the match - tap BACK"
		_refresh()
		push_error("Co-op match failed to start: %d" % err)

func _on_connected() -> void:
	print("COOP client connected id=", multiplayer.get_unique_id())
	rpc_id(1, "rpc_join", my_character, my_preset)
	sent_join = true

@rpc("any_peer", "reliable")
func rpc_join(character: String, preset: int) -> void:
	if role != "host":
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var reason: String = session.join(peer_id, character, preset)
	print("COOP host join peer=", peer_id, " char=", character, " preset=", preset, " result=", reason if reason != "" else "ok")
	_broadcast()
	if reason == "" and not from_menu:
		# Host readies once a second player is seated (test driver only;
		# from the phone menu the player presses READY themselves).
		session.set_ready(1, true)
		_broadcast()

@rpc("any_peer", "reliable")
func rpc_look(character: String, preset: int) -> void:
	if role != "host":
		return
	session.set_look(multiplayer.get_remote_sender_id(), character, preset)
	_broadcast()

func _my_seat() -> Dictionary:
	if role == "host":
		return session.seat_of(1)
	if role == "client" and multiplayer.multiplayer_peer != null:
		return session.seat_of(multiplayer.get_unique_id())
	return {}

func _cycle_look(character_step: int, preset_step: int) -> void:
	# Wardrobe before Ready (session locks look while Ready). A rejected
	# change (Ready lock / character taken) must not move the local look
	# or the saved file away from the seat the host actually holds.
	# Character cycling skips characters already seated in this lobby.
	var seat := _my_seat()
	if not seat.is_empty() and bool(seat["ready"]):
		menu_note = "Wardrobe locked while READY - un-Ready to change"
		_refresh()
		return
	var next_character := my_character
	if character_step != 0:
		var ci := Presets.CHARACTERS.find(my_character)
		for step in range(1, Presets.CHARACTERS.size() + 1):
			var candidate: String = Presets.CHARACTERS[posmod(ci + character_step * step, Presets.CHARACTERS.size())]
			var taken := false
			for s in session.seats:
				if String(s["character"]) == candidate and s != seat:
					taken = true
			if not taken:
				next_character = candidate
				break
	var next_preset := posmod(my_preset + preset_step, 5)
	if role == "host":
		var reason: String = session.set_look(1, next_character, next_preset)
		if reason != "":
			menu_note = "Look locked (%s)" % reason
			_refresh()
			return
	my_character = next_character
	my_preset = next_preset
	Presets.save_look(my_character, my_preset)
	menu_note = ""
	if role == "host":
		_broadcast()
	elif role == "client" and sent_join:
		rpc_id(1, "rpc_look", my_character, my_preset)
	_refresh()

func _toggle_ready() -> void:
	var seat := _my_seat()
	if seat.is_empty() or session.phase != "lobby":
		return
	var next_ready := not bool(seat["ready"])
	if role == "host":
		session.set_ready(1, next_ready)
		_broadcast()
	elif role == "client":
		sent_ready = next_ready
		rpc_id(1, "rpc_ready", next_ready)
	menu_note = "READY - waiting for the squad" if next_ready else ""
	_refresh()

@rpc("any_peer", "reliable")
func rpc_ready(ready: bool) -> void:
	if role != "host":
		return
	session.set_ready(multiplayer.get_remote_sender_id(), ready)
	_broadcast()

@rpc("any_peer", "reliable")
func rpc_loaded() -> void:
	if role != "host":
		return
	session.mark_loaded(multiplayer.get_remote_sender_id())
	_broadcast()

@rpc("authority", "reliable")
func sync_state(data: Dictionary) -> void:
	session.apply_snapshot(data)
	_refresh()

func _broadcast() -> void:
	_refresh()
	if role == "host" and multiplayer.multiplayer_peer != null:
		rpc("sync_state", session.snapshot())

func _process(delta: float) -> void:
	# Session clocks are wall-clock rules (60s lobby/prep, 30s loading):
	# feed real elapsed, not simulated delta, or a slow/threaded load
	# (or headless fixed-fps spin) burns the loading timeout early.
	var now_msec := Time.get_ticks_msec()
	var real_delta := delta
	if last_tick_msec > 0:
		real_delta = clampf(float(now_msec - last_tick_msec) / 1000.0, 0.0, 0.5)
	last_tick_msec = now_msec
	lobby_time += delta
	for i in avatars.size():
		if is_instance_valid(avatars[i]) and avatars[i].visible:
			var ready: bool = i < session.seats.size() and bool(session.seats[i]["ready"])
			Presets.pose(avatars[i], lobby_time, ready)
	if is_instance_valid(preview_avatar) and preview_avatar.visible:
		Presets.pose(preview_avatar, lobby_time, false)
	if finished or role == "capture" or role == "menu":
		return
	elapsed += real_delta
	if from_menu and role == "client" and not sent_join and elapsed > 8.0:
		elapsed = 0.0
		_menu_failed("No match found - HOST instead, or BACK")
		return
	if elapsed > 25.0 and not from_menu:
		_finish({"ok": false, "error": "timeout", "phase": session.phase})
		return
	if role == "host":
		var before: String = session.phase
		session.tick(real_delta)
		if session.phase != before:
			print("COOP host phase ", before, " -> ", session.phase, " reason=", session.start_reason)
			_broadcast()
		if session.phase == "loading" and not sent_loaded:
			sent_loaded = true
			_load_map_then_loaded()
	else:
		if not from_menu and sent_join and not sent_ready and not session.seat_of(multiplayer.get_unique_id()).is_empty():
			sent_ready = true
			rpc_id(1, "rpc_ready", true)
		if session.phase == "loading" and not sent_loaded:
			sent_loaded = true
			_load_map_then_loaded()
	if session.phase == "aborted":
		_finish({"ok": true, "role": role, "phase": session.phase,
			"abort_reason": session.abort_reason, "seats": session.seats,
			"map_ready": map_ready_seen})
	if from_menu and (session.phase == "prep" or session.phase == "in_match"):
		_start_match()
		return
	if session.phase == "prep":
		_finish({"ok": true, "role": role, "phase": session.phase,
			"map_ready": map_ready_seen,
			"start_reason": session.start_reason, "seats": session.seats,
			"prep_left": session.prep_left, "lobby_left": session.lobby_left})
	# Opt guard: every _refresh input changes via an event that already
	# calls _refresh (join/ready/sync/phase/broadcast/wardrobe) except the
	# 1-second countdown. Rebuilding 4 label strings + seat lines at 60fps
	# for a clock that ticks 1/s was allocation churn; refresh on second
	# or phase change only. Direct _refresh calls stay immediate.
	var clock := _displayed_clock()
	if clock != _refresh_clock or session.phase != _refresh_phase:
		_refresh()

func _finish(result: Dictionary) -> void:
	if finished:
		return
	# From the phone menu a lobby/network failure must never look like a crash:
	# keep the lobby + BACK on screen instead of quitting the whole game.
	if from_menu:
		finished = true
		if session.phase == "prep" or session.phase == "in_match":
			menu_note = "MATCH STARTING - GOOD LUCK"
		elif session.phase == "aborted":
			menu_note = "LOBBY CLOSED (%s) - TAP BACK" % session.abort_reason
		elif not bool(result.get("ok", false)):
			menu_note = "MULTIPLAYER UNAVAILABLE - TAP BACK"
		_refresh()
		print("COOP MENU RESULT ", JSON.stringify(result))
		return
	finished = true
	result["clean_exit"] = true
	print("COOP RESULT ", JSON.stringify(result))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(result, "\t"))
	get_tree().quit(0 if bool(result.get("ok", false)) else 1)

func _box(parent: Node3D, pos: Vector3, size: Vector3, hex: String, glow := 0.0, rough := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(hex)
		m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_room() -> void:
	# Angelo 2026-12-20: lobby he liked, polished. Night minimarket street:
	# neon cyan/orange, wet reflective floor, skeleton avatars (not capsules),
	# 5 clothing/color presets per character, wardrobe before Ready.
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.05, 6.3)
	cam.fov = 58
	cam.current = true
	cam.look_at_from_position(Vector3(0, 2.05, 6.3), Vector3(0, 1.0, 0))
	add_child(cam)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#0a0f1e")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.5, 0.72)
	e.ambient_light_energy = 0.75
	e.glow_enabled = true
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48, -28, 0)
	moon.light_color = Color(0.62, 0.72, 1.0)
	moon.light_energy = 0.55
	add_child(moon)
	for spec in [[Vector3(-4.6, 3.1, 1.6), Color("#22c3d6")], [Vector3(4.6, 3.1, 1.6), Color("#ff8c42")], [Vector3(0, 3.6, -1.2), Color("#ffd9a0")]]:
		var lamp := OmniLight3D.new()
		lamp.position = spec[0]
		lamp.light_color = spec[1]
		lamp.light_energy = 1.5
		lamp.omni_range = 7.5
		add_child(lamp)
	# Wet street floor + neon reflections (cheap emissive streaks, no SSR).
	_box(self, Vector3(0, -0.11, 0.6), Vector3(15, 0.2, 9), "#141a2a", 0.0, 0.28)
	for i in 9:
		var x := -6.4 + i * 1.6
		_box(self, Vector3(x, 0.005, 1.9), Vector3(0.34, 0.012, 2.6), "#22c3d6" if i % 2 == 0 else "#ff8c42", 0.55, 0.2)
	_box(self, Vector3(0, 0.01, 0.2), Vector3(11.4, 0.02, 0.16), "#f2c230", 0.35)
	# Minimarket facade behind the squad: glass, awning, OPEN neon, shelves glow.
	_box(self, Vector3(0, 2.5, -2.7), Vector3(13.4, 5.0, 0.35), "#1b2438")
	for i in 5:
		var x := -5.2 + i * 2.6
		_box(self, Vector3(x, 1.65, -2.48), Vector3(2.15, 2.5, 0.08), "#9fd8e8", 0.5, 0.15)
		for shelf in 3:
			_box(self, Vector3(x, 0.85 + shelf * 0.72, -2.42), Vector3(1.9, 0.09, 0.05), "#e8dcc0", 0.25)
			for item in 4:
				_box(self, Vector3(x - 0.72 + item * 0.48, 1.08 + shelf * 0.72, -2.40), Vector3(0.30, 0.36, 0.05), ["#e75480", "#22c3d6", "#ffd23f", "#7fe0c3"][(i + item + shelf) % 4], 0.45)
	_box(self, Vector3(0, 3.55, -2.35), Vector3(13.6, 0.55, 0.9), "#c2273a", 0.22)
	_box(self, Vector3(0, 4.35, -2.45), Vector3(6.4, 0.85, 0.18), "#0e2a3a", 0.4)
	var sign := Label3D.new()
	sign.text = "MINIMARKET"
	sign.font_size = 190
	sign.modulate = Color("#7df3ff")
	sign.outline_size = 18
	sign.outline_modulate = Color("#083a4a")
	sign.position = Vector3(0, 4.38, -2.30)
	add_child(sign)
	var open_sign := Label3D.new()
	open_sign.text = "OPEN"
	open_sign.font_size = 120
	open_sign.modulate = Color("#ff5a7a")
	open_sign.outline_size = 14
	open_sign.outline_modulate = Color("#4a0e1e")
	open_sign.position = Vector3(4.9, 2.85, -2.32)
	add_child(open_sign)
	# Squad pads with colored rings.
	for i in 4:
		var pad_x := -3.6 + i * 2.4
		var pad := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.78
		cyl.bottom_radius = 0.86
		cyl.height = 0.09
		pad.mesh = cyl
		pad.position = Vector3(pad_x, 0.045, 0)
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color("#1c2740")
		pm.roughness = 0.35
		pad.material_override = pm
		add_child(pad)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.70
		torus.outer_radius = 0.80
		ring.mesh = torus
		ring.position = Vector3(pad_x, 0.10, 0)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = COLORS[i]
		rm.emission_enabled = true
		rm.emission = COLORS[i]
		rm.emission_energy_multiplier = 1.1
		ring.material_override = rm
		add_child(ring)
		avatars.append(null)
		avatar_keys.append("")
	var layer := CanvasLayer.new()
	add_child(layer)
	feedback = Feedback.new()
	feedback.scope = "coop_lobby"
	add_child(feedback)
	# UI layout (Muse seat, PRUEBA): dark panels keep text off the bright
	# facade and clear of the 3D MINIMARKET sign. Title+status top-left,
	# squad slots under it, FIND/HOST centered low, one bottom bar for
	# BACK / wardrobe / READY. Anchored so wider/narrower screens keep
	# the same reading order; avatar/preset visuals untouched.
	var top_panel := _ui_panel(layer)
	top_panel.anchor_right = 0.335 # clear of the 3D MINIMARKET sign
	top_panel.offset_left = 24
	top_panel.offset_top = 16
	top_panel.offset_bottom = 124
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 2)
	top_panel.add_child(top_box)
	title_label = _make_label("CO-OP LOBBY", 36, Color("#ffcd72"))
	top_box.add_child(title_label)
	status_label = _make_label("", 25, Color.WHITE)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_box.add_child(status_label)
	# Squad slots top-right under Feedback: clear of the sign, the title
	# panel, and every avatar pad. 2x2 cards, state word in color.
	var seats_panel := _ui_panel(layer)
	seats_panel.anchor_left = 0.635
	seats_panel.anchor_right = 1.0
	seats_panel.offset_left = 0
	seats_panel.offset_right = -24
	seats_panel.offset_top = 76
	seats_panel.offset_bottom = 288
	var seats_box := VBoxContainer.new()
	seats_box.add_theme_constant_override("separation", 8)
	seats_panel.add_child(seats_box)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	seats_box.add_child(grid)
	for i in 4:
		var card := HBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation", 10)
		grid.add_child(card)
		var chip := ColorRect.new()
		chip.color = COLORS[i]
		chip.custom_minimum_size = Vector2(10, 62)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(chip)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 0)
		card.add_child(texts)
		var slot := _make_label("", 23, Color.WHITE)
		texts.add_child(slot)
		slot_labels.append(slot)
		var state := _make_label("", 22, Color("#9fb4d8"))
		texts.add_child(state)
		slot_state_labels.append(state)
	timer_label = _make_label("", 23, Color("#7df3ff"))
	seats_box.add_child(timer_label)
	if from_menu:
		# FIND MATCH / HOST: equal size, plain subtitle, own accent color.
		var choice := HBoxContainer.new()
		choice.anchor_left = 0.5
		choice.anchor_right = 0.5
		choice.anchor_top = 1.0
		choice.anchor_bottom = 1.0
		choice.offset_left = -356
		choice.offset_right = 356
		choice.offset_top = -256
		choice.offset_bottom = -156
		choice.add_theme_constant_override("separation", 32)
		layer.add_child(choice)
		find_button = _lobby_button("FIND MATCH\nJoin an open lobby", Vector2(340, 100), 29, Color("#22d3ee"))
		find_button.pressed.connect(_start_client)
		choice.add_child(find_button)
		host_button = _lobby_button("HOST\nCreate your lobby", Vector2(340, 100), 29, Color("#ff8c42"))
		host_button.pressed.connect(_start_host)
		choice.add_child(host_button)
		find_button.focus_neighbor_right = host_button.get_path()
		host_button.focus_neighbor_left = find_button.get_path()
	# Bottom bar backing (controls sit on top of it).
	var bottom_panel := _ui_panel(layer)
	bottom_panel.anchor_right = 1.0
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_left = 24
	bottom_panel.offset_right = -24
	bottom_panel.offset_top = -116
	bottom_panel.offset_bottom = -16
	var wardrobe_x := 232.0 if from_menu else 40.0
	look_label = _make_label("", 24, Color("#fafff1"))
	look_label.anchor_top = 1.0
	look_label.anchor_bottom = 1.0
	look_label.offset_left = wardrobe_x
	look_label.offset_top = -108
	look_label.offset_bottom = -76
	layer.add_child(look_label)
	var row := HBoxContainer.new()
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = wardrobe_x
	row.offset_top = -72
	row.offset_bottom = -20
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)
	for spec in [["< HERO", -1, 0], ["HERO >", 1, 0], ["< OUTFIT", 0, -1], ["OUTFIT >", 0, 1]]:
		var b := _lobby_button(spec[0], Vector2(150, 52), 24)
		b.pressed.connect(_cycle_look.bind(spec[1], spec[2]))
		row.add_child(b)
		wardrobe_buttons.append(b)
	if from_menu:
		back_button = _lobby_button("BACK", Vector2(180, 64), 27)
		back_button.anchor_top = 1.0
		back_button.anchor_bottom = 1.0
		back_button.offset_left = 40
		back_button.offset_right = 220
		back_button.offset_top = -92
		back_button.offset_bottom = -28
		back_button.pressed.connect(_leave_to_menu)
		layer.add_child(back_button)
		ready_button = _lobby_button("READY", Vector2(284, 72), 32, Color("#7fe07a"), Color(0.08, 0.32, 0.12, 0.96))
		ready_button.toggle_mode = true
		ready_button.anchor_left = 1.0
		ready_button.anchor_right = 1.0
		ready_button.anchor_top = 1.0
		ready_button.anchor_bottom = 1.0
		ready_button.offset_left = -324
		ready_button.offset_right = -40
		ready_button.offset_top = -100
		ready_button.offset_bottom = -28
		ready_button.pressed.connect(_toggle_ready)
		layer.add_child(ready_button)
		find_button.focus_neighbor_bottom = wardrobe_buttons[0].get_path()
		host_button.focus_neighbor_bottom = ready_button.get_path()
		back_button.focus_neighbor_right = wardrobe_buttons[0].get_path()
		ready_button.focus_neighbor_left = wardrobe_buttons[3].get_path()

func _ui_panel(layer: CanvasLayer) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.10, 0.86)
	style.border_color = Color(0.20, 0.45, 0.62, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	return panel

func _make_label(text: String, points: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", Color("#0a0f1e"))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _lobby_button(text: String, min_size: Vector2, points: int, accent := Color("#33507e"), pressed_bg := Color(0.30, 0.22, 0.05, 0.94)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", points)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color("#ffcd72"))
	b.add_theme_color_override("font_focus_color", Color("#ffcd72"))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.02, 0.04, 0.10, 0.88)
	normal.border_color = accent
	normal.set_border_width_all(3 if accent != Color("#33507e") else 2)
	normal.set_corner_radius_all(14)
	normal.set_content_margin_all(10)
	b.add_theme_stylebox_override("normal", normal)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0.05, 0.16, 0.24, 0.94)
	focus.border_color = Color("#22d3ee")
	focus.set_border_width_all(3)
	b.add_theme_stylebox_override("hover", focus)
	b.add_theme_stylebox_override("focus", focus)
	var pressed := focus.duplicate() as StyleBoxFlat
	pressed.bg_color = pressed_bg
	pressed.border_color = Color("#ffcd72")
	b.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.02, 0.04, 0.10, 0.45)
	b.add_theme_stylebox_override("disabled", disabled)
	return b

func _clock(seconds: float) -> String:
	var total := int(ceil(maxf(0.0, seconds)))
	return "%d:%02d" % [total / 60, total % 60]

func _displayed_clock() -> int:
	match session.phase:
		"lobby":
			return int(ceil(maxf(0.0, session.lobby_left)))
		"loading":
			return int(ceil(maxf(0.0, session.loading_left)))
		"prep":
			return int(ceil(maxf(0.0, session.prep_left)))
	return -1

func _refresh() -> void:
	if status_label == null:
		return
	_refresh_clock = _displayed_clock()
	_refresh_phase = session.phase
	if menu_note != "":
		status_label.text = menu_note
	elif session.phase == "loading":
		status_label.text = "LOADING MAP..."
	elif session.phase == "prep" or session.phase == "in_match":
		status_label.text = "MATCH STARTING - GOOD LUCK"
	elif session.phase == "aborted":
		status_label.text = "LOBBY CLOSED (%s) - TAP BACK" % session.abort_reason
	else:
		status_label.text = "%d/4 players  •  %d ready" % [session.seats.size(), session.ready_count()]
	if look_label != null:
		var data: Array = Presets.preset_data(my_character, my_preset)
		look_label.text = "WARDROBE: %s  •  outfit %d/5 %s" % [Presets.NAMES.get(my_character, my_character), my_preset + 1, data[0]]
	# Menu-flow controls follow the real state: choice until seated,
	# READY only while seated in the lobby, wardrobe locked while Ready.
	var seat := _my_seat()
	var seated: bool = not seat.is_empty()
	var i_am_ready: bool = seated and bool(seat["ready"])
	if find_button != null:
		find_button.visible = role == "menu"
		host_button.visible = role == "menu"
	if ready_button != null:
		ready_button.visible = seated and session.phase == "lobby"
		ready_button.set_pressed_no_signal(i_am_ready)
		ready_button.text = "READY ✓" if i_am_ready else "READY"
		ready_button.tooltip_text = "Tap to undo" if i_am_ready else "Tap when you are ready"
	for b in wardrobe_buttons:
		b.disabled = i_am_ready or session.phase != "lobby"
	# Before seating (menu choice) your own avatar previews on pad 1 so
	# wardrobe changes are visible before FIND MATCH / HOST.
	var show_preview: bool = from_menu and not seated and session.phase == "lobby"
	var want_preview_key := "%s/%d" % [my_character, my_preset] if show_preview else ""
	if want_preview_key != preview_key:
		preview_key = want_preview_key
		if is_instance_valid(preview_avatar):
			preview_avatar.queue_free()
			preview_avatar = null
		if want_preview_key != "":
			preview_avatar = Presets.build_avatar(my_character, my_preset)
			preview_avatar.position = Vector3(-3.6, 0.10, 0)
			preview_avatar.set_meta("pose_phase", 0.0)
			add_child(preview_avatar)
	if is_instance_valid(preview_avatar):
		preview_avatar.visible = show_preview
	var my_peer := 1 if role == "host" else (multiplayer.get_unique_id() if multiplayer.multiplayer_peer != null else -1)
	for i in 4:
		if i < slot_labels.size():
			if i < session.seats.size():
				var s: Dictionary = session.seats[i]
				var who := "YOU" if int(s["peer"]) == my_peer else "PLAYER"
				slot_labels[i].text = "%d  %s · %s" % [i + 1, who, Presets.NAMES.get(String(s["character"]), String(s["character"]))]
				var is_ready := bool(s["ready"])
				slot_state_labels[i].text = "READY ✓" if is_ready else "NOT READY"
				slot_state_labels[i].add_theme_color_override("font_color", Color("#7fe07a") if is_ready else Color("#ffcd72"))
			else:
				slot_labels[i].text = "%d  OPEN SLOT" % (i + 1)
				slot_state_labels[i].text = "WAITING"
				slot_state_labels[i].add_theme_color_override("font_color", Color("#9fb4d8"))
		var key := ""
		if i < session.seats.size():
			key = "%s/%d" % [session.seats[i]["character"], int(session.seats[i]["preset"])]
		if key != avatar_keys[i]:
			avatar_keys[i] = key
			if is_instance_valid(avatars[i]):
				avatars[i].queue_free()
				avatars[i] = null
			if key != "":
				var av: Node3D = Presets.build_avatar(session.seats[i]["character"], int(session.seats[i]["preset"]))
				av.position = Vector3(-3.6 + i * 2.4, 0.10, 0)
				av.rotation.y = 0.0 # eyes at +z: faces camera / Angelo
				av.set_meta("pose_phase", float(i) * 1.37)
				add_child(av)
				avatars[i] = av
		if is_instance_valid(avatars[i]):
			avatars[i].visible = i < session.seats.size()
	if role == "menu":
		timer_label.text = "2-4 players  •  all READY starts early"
	elif session.phase == "lobby":
		timer_label.text = "Lobby %s  •  all READY starts early" % _clock(session.lobby_left)
	elif session.phase == "loading":
		timer_label.text = "LOADING MAP... %s" % _clock(session.loading_left)
	elif session.phase == "prep":
		timer_label.text = "PREP %s  •  get ready" % _clock(session.prep_left)
	else:
		timer_label.text = session.phase.to_upper()

func _capture() -> void:
	# Honest stills: 2 seated + Ready, then loading, then prep. 2 seats open.
	session.join(1, "hero_a", 1)
	session.join(2, "hero_b", 2)
	session.set_ready(1, true)
	session.set_ready(2, true)
	_refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	_save_frame("1_lobby.png")
	session.mark_loaded(1)
	session.mark_loaded(2)
	_refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	_save_frame("2_prep.png")
	feedback.scope = "coop_prep"
	feedback.phase = session.phase
	feedback._toggle()
	feedback.edit.text = "agent playtest: lobby clear, Ready visible"
	await get_tree().process_frame
	await get_tree().process_frame
	_save_frame("3_feedback.png")
	var note: Dictionary = feedback.save_note(feedback.edit.text)
	print("FEEDBACK SAVED local=", note.get("saved_local"), " url_clean=", not feedback.github_issue_url().contains("?"))
	_finish({"ok": true, "role": "capture", "phase": session.phase, "seats": session.seats})

func _save_frame(name: String) -> void:
	if out_path == "":
		return
	DirAccess.make_dir_recursive_absolute(out_path)
	get_viewport().get_texture().get_image().save_png(out_path.path_join(name))
