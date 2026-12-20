extends Node3D
## Co-op lobby (PRUEBA): interactive LAN host/join UI + 2P lobby seats.
## Default (no CLI role) = player flow: CREATE LOBBY shows this device's
## LAN IP + short local code; JOIN takes the host IP or that code
## (coop/lan_join.gd). Same Wi-Fi only -- no internet matchmaking, no
## service. WebSocket transport (UDP loopback blocked in VM; also fits a
## future relay). Host validates seats/Ready via coop/coop_session.gd.
## Test driver (auto Ready, quits at prep/aborted, JSON result):
##   godot --path . res://coop/coop_lobby.tscn -- --role=host --announce=/tmp/host.json --out=/tmp/host_result.json
##   godot --path . res://coop/coop_lobby.tscn -- --role=client --join=XXXX-XXXX --out=/tmp/client.json
##   godot --path . res://coop/coop_lobby.tscn -- --role=capture --out=/tmp/frames
const Session := preload("res://coop/coop_session.gd")
const Lan := preload("res://coop/lan_join.gd")
const Feedback := preload("res://coop/feedback_button.gd")
var feedback: CanvasLayer
const PORT := Lan.DEFAULT_PORT
const CONNECT_TIMEOUT := 8.0
const COLORS := [Color(0.95, 0.45, 0.35), Color(0.35, 0.75, 0.95), Color(0.55, 0.9, 0.45), Color(0.95, 0.8, 0.3)]
const JOIN_ERRORS := {
	"empty": "Type the host IP or code first.",
	"bad_code": "That code is not valid. Check it and try again.",
	"bad_ip": "That IP is not valid. Example: 192.168.1.20",
	"not_lan": "That is a public IP. LAN join needs a local IP (192.168.x.x).",
	"bad_port": "That port is not valid.",
	"bad_host": "That host name is not valid.",
	"bad_scheme": "Type just the IP or code, no http://.",
	"tls_not_supported": "Type just the IP or code.",
	"character_taken": "All characters are taken in that lobby.",
	"room_full": "That lobby is full (4 players).",
	"session_started": "That match already started.",
}

var role := "menu" # menu (player) | host | client | capture (test driver)
var out_path := ""
var announce_path := ""
var announce_ip := ""
var join_target := "127.0.0.1"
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
var finish_scheduled := false
var status_label: Label
var seats_label: Label
var timer_label: Label
var avatars: Array = []
var map_loading := false
var map_ready_seen := false
var drop_mode := "" # "" | "client" | "host" (test driver)
var from_menu := false # true when opened from title MULTIPLAYER (LAN)
var back_button: Button # alias of panel back_btn (entry smoke / menu path)
var note_label: Label
# Interactive state
var mode := "idle" # idle | hosting | connecting | joined
var connect_left := 0.0
var host_ip := ""
var host_code := ""
var panel: PanelContainer
var code_label: Label
var join_edit: LineEdit
var host_btn: Button
var join_btn: Button
var ready_btn: Button
var leave_btn: Button
var back_btn: Button
var msg_label: Label

func _test_driver() -> bool:
	return role == "host" or role == "client"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			role = arg.trim_prefix("--role=")
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--join="):
			join_target = arg.trim_prefix("--join=")
		elif arg.begins_with("--announce-ip="):
			announce_ip = arg.trim_prefix("--announce-ip=")
		elif arg.begins_with("--announce="):
			announce_path = arg.trim_prefix("--announce=")
		elif arg.begins_with("--character="):
			my_character = arg.trim_prefix("--character=")
		elif arg.begins_with("--preset="):
			my_preset = int(arg.trim_prefix("--preset="))
		elif arg.begins_with("--lobby-seconds="):
			lobby_seconds = float(arg.trim_prefix("--lobby-seconds="))
		elif arg.begins_with("--prep-seconds="):
			prep_seconds = float(arg.trim_prefix("--prep-seconds="))
		elif arg.begins_with("--drop="):
			drop_mode = arg.trim_prefix("--drop=")
	if get_tree().has_meta("coop_from_menu") and bool(get_tree().get_meta("coop_from_menu")):
		from_menu = true # menu path: idle LAN panel, player picks host/join
		get_tree().remove_meta("coop_from_menu")
	session = Session.new(lobby_seconds, prep_seconds)
	_build_room()
	if role == "host":
		if my_character == "":
			my_character = "hero_a"
		start_host()
	elif role == "client":
		if my_character == "hero_a" and not _arg_given("--character="):
			my_character = "hero_b"
			my_preset = 2
		start_join(join_target)
	elif role == "capture":
		_capture()
	_refresh()

func _arg_given(prefix: String) -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return true
	return false

func _msg(text: String) -> void:
	if msg_label:
		msg_label.text = text
	print("COOP ", role, "/", mode, " ", text)

## --- Host / join / leave (player UI and test driver share these) ---

func start_host() -> void:
	if mode != "idle":
		return
	session = Session.new(lobby_seconds, prep_seconds)
	sent_ready = false
	sent_loaded = false
	map_loading = false
	session.join(1, my_character, my_preset)
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(PORT)
	if err != OK:
		_msg("Could not host (port %d busy?). Error %d." % [PORT, err])
		if _test_driver():
			_finish({"ok": false, "error": "create_server %d" % err})
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	mode = "hosting"
	host_ip = announce_ip if announce_ip != "" else Lan.best_lan_ip()
	if host_ip == "":
		host_ip = "127.0.0.1" # no LAN iface (VM): same-device only, say so
	host_code = Lan.make_code(host_ip, PORT)
	_msg("Lobby open. Share the IP or code (same Wi-Fi).")
	print("COOP host listening ip=", host_ip, " code=", host_code, " port=", PORT)
	if announce_path != "":
		var f := FileAccess.open(announce_path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"ip": host_ip, "code": host_code, "port": PORT}))
	_refresh()

func start_join(target: String) -> void:
	if mode != "idle":
		return
	var parsed: Dictionary = Lan.parse_target(target)
	if not bool(parsed["ok"]):
		_msg(String(JOIN_ERRORS.get(String(parsed["error"]), "Check the IP or code.")))
		if _test_driver():
			_finish({"ok": false, "error": "parse_" + String(parsed["error"])})
		return
	session = Session.new(lobby_seconds, prep_seconds)
	sent_join = false
	sent_ready = false
	sent_loaded = false
	map_loading = false
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client(String(parsed["url"]))
	if err != OK:
		_msg("Could not connect. Same Wi-Fi? Check IP/code. (Error %d)" % err)
		if _test_driver():
			_finish({"ok": false, "error": "create_client %d" % err})
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
		multiplayer.server_disconnected.connect(_on_server_disconnected)
		multiplayer.connection_failed.connect(_on_connection_failed)
	mode = "connecting"
	connect_left = CONNECT_TIMEOUT
	_msg("Connecting to %s ..." % String(parsed["host"]))
	print("COOP client joining kind=", parsed["kind"], " host=", parsed["host"], " port=", parsed["port"])
	_refresh()

func leave_lobby(reason: String = "") -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	mode = "idle"
	host_ip = ""
	host_code = ""
	sent_join = false
	sent_ready = false
	sent_loaded = false
	map_loading = false
	session = Session.new(lobby_seconds, prep_seconds)
	if reason != "":
		_msg(reason)
	_refresh()

func _on_connection_failed() -> void:
	print("COOP client connection_failed")
	if _test_driver():
		_finish({"ok": false, "error": "connection_failed"})
	else:
		leave_lobby("No lobby answered. Same Wi-Fi? Check IP/code.")

func _on_peer_disconnected(peer_id: int) -> void:
	print("COOP host peer_disconnected id=", peer_id, " phase=", session.phase)
	session.leave(peer_id)
	_broadcast()

func _on_server_disconnected() -> void:
	print("COOP client server_disconnected phase=", session.phase)
	# Host quitting right at prep (test driver) must not read as an abort:
	# prep already proves both loaded. Only earlier phases abort.
	if _test_driver() and session.phase == "prep":
		_finish({"ok": true, "role": role, "phase": "prep", "character": my_character,
			"map_ready": map_ready_seen, "start_reason": session.start_reason,
			"seats": session.seats, "prep_left": session.prep_left,
			"lobby_left": session.lobby_left})
		return
	session.host_left()
	if _test_driver():
		_finish({"ok": true, "role": role, "phase": session.phase, "character": my_character,
			"abort_reason": session.abort_reason, "seats": session.seats})
	else:
		leave_lobby("Host left. Lobby closed.")

## Loaded only when the real map scene is threaded-loaded, instantiated
## and has rendered physics frames (coop_map.map_ready). No timer guess.
func _load_map_then_loaded() -> void:
	if map_loading:
		return
	map_loading = true
	if drop_mode == role:
		await get_tree().create_timer(0.3).timeout
		print("COOP ", role, " dropping during loading (test)")
		_finish({"ok": true, "role": role, "dropped": true, "phase": session.phase})
		return
	var err := ResourceLoader.load_threaded_request("res://coop/coop_map.tscn")
	if err != OK:
		_finish({"ok": false, "error": "load_threaded_request %d" % err})
		return
	while ResourceLoader.load_threaded_get_status("res://coop/coop_map.tscn") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed: PackedScene = ResourceLoader.load_threaded_get("res://coop/coop_map.tscn")
	if packed == null:
		_finish({"ok": false, "error": "map packed null"})
		return
	var map: Node = packed.instantiate()
	add_child(map)
	await map.map_ready
	map_ready_seen = true
	print("COOP ", role, " map_ready -> Loaded")
	if mode == "hosting":
		session.mark_loaded(1)
		_broadcast()
	else:
		rpc_id(1, "rpc_loaded")

func _on_connected() -> void:
	print("COOP client connected id=", multiplayer.get_unique_id())
	mode = "joined"
	rpc_id(1, "rpc_join", my_character, my_preset)
	sent_join = true
	_msg("Connected. Taking a seat...")
	_refresh()

@rpc("any_peer", "reliable")
func rpc_join(character: String, preset: int) -> void:
	if mode != "hosting":
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var reason: String = session.join(peer_id, character, preset)
	print("COOP host join peer=", peer_id, " char=", character, " preset=", preset, " result=", reason if reason != "" else "ok")
	if reason != "":
		var taken: Array[String] = []
		for s in session.seats:
			taken.append(String(s["character"]))
		rpc_id(peer_id, "rpc_join_rejected", reason, taken)
		return
	_broadcast()
	if _test_driver():
		# Host readies once a second player is seated (test driver only;
		# a real host taps READY like everyone else).
		session.set_ready(1, true)
		_broadcast()

@rpc("authority", "reliable")
func rpc_join_rejected(reason: String, taken: Array) -> void:
	print("COOP client join rejected reason=", reason, " taken=", taken)
	if reason == "character_taken":
		for c in Session.CHARACTERS:
			if not taken.has(c):
				my_character = c
				_msg("Character taken. Switching to %s..." % c)
				rpc_id(1, "rpc_join", my_character, my_preset)
				return
	if _test_driver():
		_finish({"ok": false, "error": "join_" + reason})
	else:
		leave_lobby(String(JOIN_ERRORS.get(reason, "Join rejected: " + reason)))

@rpc("any_peer", "reliable")
func rpc_ready(ready: bool) -> void:
	if mode != "hosting":
		return
	session.set_ready(multiplayer.get_remote_sender_id(), ready)
	_broadcast()

@rpc("any_peer", "reliable")
func rpc_loaded() -> void:
	if mode != "hosting":
		return
	session.mark_loaded(multiplayer.get_remote_sender_id())
	_broadcast()

@rpc("authority", "reliable")
func sync_state(data: Dictionary) -> void:
	session.apply_snapshot(data)
	_refresh()

func _broadcast() -> void:
	_refresh()
	if mode == "hosting" and multiplayer.multiplayer_peer != null:
		rpc("sync_state", session.snapshot())

func _my_peer_id() -> int:
	return 1 if mode == "hosting" else multiplayer.get_unique_id()

func _toggle_ready() -> void:
	var seat: Dictionary = session.seat_of(_my_peer_id())
	if seat.is_empty() or session.phase != "lobby":
		return
	var next := not bool(seat["ready"])
	if mode == "hosting":
		session.set_ready(1, next)
		_broadcast()
	elif mode == "joined":
		rpc_id(1, "rpc_ready", next)
	_refresh()

func _process(delta: float) -> void:
	if finished or role == "capture":
		return
	if mode == "connecting":
		connect_left -= delta
		if connect_left <= 0.0:
			if _test_driver():
				_finish({"ok": false, "error": "connect_timeout"})
			else:
				leave_lobby("No lobby answered. Same Wi-Fi? Check IP/code.")
			return
	if _test_driver():
		elapsed += delta
		if elapsed > 25.0:
			_finish({"ok": false, "error": "timeout", "phase": session.phase})
			return
	if mode == "hosting":
		var before: String = session.phase
		session.tick(delta)
		if session.phase != before:
			print("COOP host phase ", before, " -> ", session.phase, " reason=", session.start_reason)
			_broadcast()
			if not _test_driver() and session.phase == "prep":
				_msg("Everyone loaded. Prep!")
		if session.phase == "loading" and not sent_loaded:
			sent_loaded = true
			_load_map_then_loaded()
	elif mode == "joined":
		if _test_driver() and sent_join and not sent_ready and not session.seat_of(multiplayer.get_unique_id()).is_empty():
			sent_ready = true
			rpc_id(1, "rpc_ready", true)
		if session.phase == "loading" and not sent_loaded:
			sent_loaded = true
			_load_map_then_loaded()
	if _test_driver():
		if session.phase == "aborted":
			_finish({"ok": true, "role": role, "phase": session.phase,
				"abort_reason": session.abort_reason, "seats": session.seats,
				"map_ready": map_ready_seen})
		if session.phase == "prep" and not finish_scheduled:
			# Host: broadcast prep and give the client a beat to receive it
			# before this process exits, or it reads as host_left mid-loading.
			finish_scheduled = true
			_broadcast()
			# Capture now: the peer exiting during the wait must not shrink
			# the reported seats (leave() in prep removes its seat).
			var result := {"ok": true, "role": role, "phase": session.phase,
				"map_ready": map_ready_seen, "character": my_character,
				"start_reason": session.start_reason,
				"seats": session.seats.duplicate(true),
				"prep_left": session.prep_left, "lobby_left": session.lobby_left}
			await get_tree().create_timer(0.75 if mode == "hosting" else 0.0).timeout
			_finish(result)
	_refresh()

func _finish(result: Dictionary) -> void:
	if finished:
		return
	# From the phone menu a lobby/network failure must never look like a
	# crash (930 lesson): keep lobby + BACK on screen, never quit the game.
	if from_menu:
		finished = true
		if status_label != null:
			status_label.text = "CO-OP LOBBY (PRUEBA)" if bool(result.get("ok", false)) else "MULTIPLAYER UNAVAILABLE - TAP BACK"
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

func _build_room() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3.2, 8.5)
	cam.look_at_from_position(Vector3(0, 3.2, 8.5), Vector3(0, 1.2, 0))
	add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	add_child(light)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.1, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.7)
	env.environment = e
	add_child(env)
	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(14, 0.2, 8)
	floor_mesh.mesh = box
	floor_mesh.position.y = -0.1
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.16, 0.18, 0.24)
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	for i in 4:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.42
		cap.height = 1.8
		body.mesh = cap
		body.position = Vector3(-3.6 + i * 2.4, 0.9, 0)
		var m := StandardMaterial3D.new()
		m.albedo_color = COLORS[i]
		body.material_override = m
		add_child(body)
		avatars.append(body)
	var layer := CanvasLayer.new()
	add_child(layer)
	feedback = Feedback.new()
	feedback.scope = "coop_lobby"
	add_child(feedback)
	status_label = _label(layer, Vector2(40, 24), 44)
	seats_label = _label(layer, Vector2(40, 90), 30)
	timer_label = _label(layer, Vector2(40, 470), 34)
	note_label = _label(layer, Vector2(40, 545), 24)
	note_label.text = "Same Wi-Fi LAN. Find Match entre redes aun no activo."
	_build_panel(layer)

func _build_panel(layer: CanvasLayer) -> void:
	panel = PanelContainer.new()
	panel.name = "LanJoinPanel"
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-540, -470)
	panel.size = Vector2(500, 430)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "MULTIPLAYER  •  SAME WI-FI (LAN)"
	title.add_theme_font_size_override("font_size", 26)
	v.add_child(title)
	host_btn = _panel_button(v, "CREATE LOBBY (HOST)")
	host_btn.pressed.connect(func() -> void: start_host())
	code_label = Label.new()
	code_label.add_theme_font_size_override("font_size", 28)
	code_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(code_label)
	join_edit = LineEdit.new()
	join_edit.name = "JoinTarget"
	join_edit.placeholder_text = "Host IP or code  e.g. 192.168.1.20"
	join_edit.custom_minimum_size = Vector2(0, 64)
	join_edit.add_theme_font_size_override("font_size", 28)
	join_edit.text_submitted.connect(func(_t: String) -> void: start_join(join_edit.text))
	v.add_child(join_edit)
	join_btn = _panel_button(v, "JOIN LOBBY")
	join_btn.pressed.connect(func() -> void: start_join(join_edit.text))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	ready_btn = _panel_button(row, "READY")
	ready_btn.pressed.connect(_toggle_ready)
	leave_btn = _panel_button(row, "LEAVE")
	leave_btn.pressed.connect(func() -> void: leave_lobby("Left the lobby."))
	back_btn = _panel_button(row, "BACK")
	back_btn.pressed.connect(func() -> void:
		leave_lobby()
		get_tree().change_scene_to_file("res://menu/title.tscn"))
	back_button = back_btn
	msg_label = Label.new()
	msg_label.add_theme_font_size_override("font_size", 24)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_label.custom_minimum_size = Vector2(0, 64)
	v.add_child(msg_label)

func _panel_button(parent: Container, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 64)
	b.add_theme_font_size_override("font_size", 26)
	parent.add_child(b)
	return b

func _label(layer: CanvasLayer, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(l)
	return l

func _refresh() -> void:
	if status_label == null:
		return
	status_label.text = "CO-OP LOBBY  •  LAN (PRUEBA)"
	var lines: Array[String] = []
	for i in 4:
		if i < session.seats.size():
			var s: Dictionary = session.seats[i]
			lines.append("Seat %d: %s  preset %d  %s" % [i + 1, s["character"], int(s["preset"]) + 1, "READY" if bool(s["ready"]) else "not ready"])
		else:
			lines.append("Seat %d: OPEN" % (i + 1))
		avatars[i].visible = i < session.seats.size()
	seats_label.text = "\n".join(lines)
	if mode == "idle" and session.seats.is_empty():
		timer_label.text = "Create a lobby or join with IP/code"
	elif session.phase == "lobby":
		timer_label.text = "Lobby %ds  •  Wardrobe before Ready" % int(ceil(session.lobby_left))
	elif session.phase == "loading":
		timer_label.text = "LOADING MAP... %ds" % int(ceil(session.loading_left))
	elif session.phase == "prep":
		timer_label.text = "PREP %ds  •  get ready" % int(ceil(session.prep_left))
	else:
		timer_label.text = session.phase.to_upper()
	# Panel state follows mode/seat; player never taps a dead control.
	if panel == null:
		return
	var seated: bool = (not session.seat_of(_my_peer_id()).is_empty()) if mode != "idle" else false
	host_btn.disabled = mode != "idle"
	join_btn.disabled = mode != "idle"
	join_edit.editable = mode == "idle"
	leave_btn.disabled = mode == "idle"
	back_btn.disabled = _test_driver()
	ready_btn.disabled = not seated or session.phase != "lobby"
	var my_seat: Dictionary = session.seat_of(_my_peer_id()) if seated else {}
	ready_btn.text = "READY: ON" if seated and bool(my_seat.get("ready", false)) else "READY"
	if mode == "hosting":
		code_label.text = "IP: %s\nCODE: %s" % [host_ip, host_code]
	elif mode == "joined" or mode == "connecting":
		code_label.text = "Joined lobby (same Wi-Fi)"
	else:
		var mine := Lan.best_lan_ip()
		code_label.text = "Your IP: %s" % mine if mine != "" else "No Wi-Fi IP found yet"

func _capture() -> void:
	# Honest stills: join UI as the player sees it, then 2 seated + Ready,
	# then prep, then feedback. Panel stays visible: it is part of the lobby.
	_refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	_save_frame("0_join_ui.png")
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
