extends Node3D
## Co-op LAN lobby (PRUEBA, Dot/Angelo 2026-12-22). Own 3D room.
## HOST opens a session on this device; FIND MATCH discovers it by UDP
## broadcast on the same Wi-Fi (no code/IP typed). Ready is manual;
## Loaded fires only when the real map rendered. Internet matchmaking
## between networks is a separate block.
## Run: godot --path . res://coop/coop_lobby.tscn -- --role=host --auto-ready --out=/tmp/host.json
##      godot --path . res://coop/coop_lobby.tscn -- --role=client --auto-ready --out=/tmp/client.json
##      godot --path . res://coop/coop_lobby.tscn -- --role=capture --out=/tmp/frames
const Session := preload("res://coop/coop_session.gd")
const Feedback := preload("res://coop/feedback_button.gd")
var feedback: CanvasLayer
const PORT := Session.GAME_PORT
const DISCOVERY_PORT := Session.DISCOVERY_PORT
const COLORS := [Color(0.95, 0.45, 0.35), Color(0.35, 0.75, 0.95), Color(0.55, 0.9, 0.45), Color(0.95, 0.8, 0.3)]

var role := "capture"
var out_path := ""
var lobby_seconds := 60.0
var prep_seconds := 60.0
var session: RefCounted
var my_character := preload("res://characters/angelo/angelo_characters.gd").selected_id()
var my_preset := 1
var elapsed := 0.0
var sent_join := false
var sent_ready := false
var sent_loaded := false
var finished := false
var status_label: Label
var seats_label: Label
var timer_label: Label
var avatars: Array = []
var map_loading := false
var map_ready_seen := false
var drop_mode := "" # "" | "client" | "host" (test driver)
var from_menu := false
var auto_ready := false # test driver only; players press READY themselves
var host_ip_arg := "" # test driver only; players use FIND MATCH discovery
var frames_dir := ""
var frame_timer := 0.0
var frame_index := 0
var discovery: PacketPeerUDP
var searching := false
var search_left := 0.0
var broadcast_timer := 0.0
var found_host_ip := ""
var lan_status := ""
var host_button: Button
var find_button: Button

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
		elif arg == "--auto-ready":
			auto_ready = true
		elif arg.begins_with("--host-ip="):
			host_ip_arg = arg.trim_prefix("--host-ip=")
		elif arg.begins_with("--frames="):
			frames_dir = arg.trim_prefix("--frames=")
	if get_tree().has_meta("coop_from_menu") and bool(get_tree().get_meta("coop_from_menu")):
		from_menu = true
		role = "menu" # player picks HOST or FIND MATCH; nothing auto-starts
		get_tree().remove_meta("coop_from_menu")
	session = Session.new(lobby_seconds, prep_seconds)
	_build_room()
	if role == "host":
		_start_host()
	elif role == "client":
		my_preset = 2
		if host_ip_arg != "":
			_connect_client(host_ip_arg, PORT)
		else:
			_start_find()
	elif role == "menu":
		lan_status = "HOST a session or FIND MATCH on this Wi-Fi"
	else:
		_capture()
	_refresh()

func _start_host() -> void:
	role = "host"
	my_preset = 1
	if session.seat_of(1).is_empty():
		session.join(1, my_character, my_preset)
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(PORT, "*")
	if err != OK:
		lan_status = "HOST FAILED - TAP BACK"
		_finish({"ok": false, "error": "create_server %d" % err})
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	# Answer FIND MATCH broadcasts while the lobby is open.
	discovery = PacketPeerUDP.new()
	var derr := discovery.bind(DISCOVERY_PORT, "*")
	if derr != OK:
		print("COOP discovery bind failed err=", derr)
		discovery = null
	lan_status = "HOSTING on this Wi-Fi - waiting for players"
	print("COOP host listening port=", PORT, " discovery=", DISCOVERY_PORT, " addrs=", IP.get_local_addresses())
	_hide_menu_buttons()
	_refresh()

func _start_find() -> void:
	role = "client"
	my_preset = 2
	searching = true
	search_left = 15.0
	broadcast_timer = 0.0
	discovery = PacketPeerUDP.new()
	discovery.set_broadcast_enabled(true)
	var err := discovery.bind(0, "*")
	if err != OK:
		searching = false
		lan_status = "FIND MATCH UNAVAILABLE - TAP BACK"
		_finish({"ok": false, "error": "discovery bind %d" % err})
		return
	lan_status = "FIND MATCH - searching this Wi-Fi..."
	print("COOP find match searching addrs=", IP.get_local_addresses())
	_hide_menu_buttons()
	_refresh()

func _broadcast_targets() -> Array[String]:
	var targets: Array[String] = ["255.255.255.255"]
	for addr in IP.get_local_addresses():
		var parts := addr.split(".")
		if parts.size() == 4 and not addr.begins_with("127."):
			var bcast := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not targets.has(bcast):
				targets.append(bcast)
	return targets

func _poll_discovery(delta: float) -> void:
	if discovery == null:
		return
	if role == "host":
		while discovery.get_available_packet_count() > 0:
			var bytes := discovery.get_packet()
			var from_ip := discovery.get_packet_ip()
			var from_port := discovery.get_packet_port()
			var data: Dictionary = Session.parse_discovery(bytes)
			if String(data.get("kind", "")) == "find" and session.phase == "lobby" and session.seats.size() < Session.MAX_SEATS:
				discovery.set_dest_address(from_ip, from_port)
				discovery.put_packet(Session.discovery_reply(PORT, session.seats.size(), session.phase))
				print("COOP discovery reply to ", from_ip, ":", from_port)
	elif searching:
		search_left -= delta
		broadcast_timer -= delta
		if broadcast_timer <= 0.0:
			broadcast_timer = 0.5
			for target in _broadcast_targets():
				discovery.set_dest_address(target, DISCOVERY_PORT)
				discovery.put_packet(Session.discovery_request())
		while discovery.get_available_packet_count() > 0:
			var bytes := discovery.get_packet()
			var from_ip := discovery.get_packet_ip()
			var data: Dictionary = Session.parse_discovery(bytes)
			if String(data.get("kind", "")) == "host" and from_ip != "":
				found_host_ip = from_ip
				searching = false
				print("COOP find match found host=", from_ip, " port=", int(data["port"]))
				discovery.close()
				discovery = null
				_connect_client(from_ip, int(data["port"]))
				return
		if search_left <= 0.0:
			searching = false
			lan_status = "NO MATCH FOUND - host must tap HOST on same Wi-Fi"
			print("COOP find match timeout")
			if from_menu:
				_show_menu_buttons()
				_refresh()
			else:
				_finish({"ok": false, "error": "find_match_timeout", "phase": session.phase})

func _connect_client(ip: String, port: int) -> void:
	lan_status = "Connecting to host..."
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client("ws://%s:%d" % [ip, port])
	if err != OK:
		lan_status = "CONNECT FAILED - TAP BACK"
		_finish({"ok": false, "error": "create_client %d" % err})
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	_refresh()

func _on_connection_failed() -> void:
	print("COOP client connection_failed")
	lan_status = "CONNECT FAILED - TAP BACK"
	if from_menu:
		_show_menu_buttons()
		_refresh()
	else:
		_finish({"ok": false, "error": "connection_failed", "phase": session.phase})

func _hide_menu_buttons() -> void:
	if host_button != null:
		host_button.visible = false
	if find_button != null:
		find_button.visible = false

func _show_menu_buttons() -> void:
	if host_button != null:
		host_button.visible = true
	if find_button != null:
		find_button.visible = true

func _on_peer_disconnected(peer_id: int) -> void:
	print("COOP host peer_disconnected id=", peer_id, " phase=", session.phase)
	session.leave(peer_id)
	_broadcast()

func _on_server_disconnected() -> void:
	print("COOP client server_disconnected phase=", session.phase)
	session.host_left()
	_finish({"ok": true, "role": role, "phase": session.phase,
		"abort_reason": session.abort_reason, "seats": session.seats})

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
	if role == "host":
		session.mark_loaded(1)
		_broadcast()
	else:
		rpc_id(1, "rpc_loaded")

func _on_connected() -> void:
	lan_status = "Connected - pick character, press READY"
	print("COOP client connected id=", multiplayer.get_unique_id())
	rpc_id(1, "rpc_join", my_character, my_preset)
	sent_join = true

@rpc("any_peer", "reliable")
func rpc_join(character: String, preset: int) -> void:
	if role != "host":
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var reason: String = session.join(peer_id, character, preset)
	if reason == "character_taken":
		for fallback in session.CHARACTERS:
			reason = session.join(peer_id, fallback, preset)
			if reason == "":
				break
	print("COOP host join peer=", peer_id, " char=", character, " preset=", preset, " result=", reason if reason != "" else "ok")
	_broadcast()
	if reason == "" and auto_ready:
		# Test driver only. Real players press READY themselves.
		session.set_ready(1, true)
		_broadcast()

@rpc("any_peer", "reliable")
func rpc_set_look(character: String, preset: int) -> void:
	if role != "host":
		return
	session.set_look(multiplayer.get_remote_sender_id(), character, preset)
	_broadcast()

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
	if finished or role == "capture":
		return
	_poll_discovery(delta)
	if frames_dir != "":
		frame_timer -= delta
		if frame_timer <= 0.0:
			frame_timer = 0.5
			_save_frame("frame_%03d.png" % frame_index)
			frame_index += 1
	if role == "menu":
		_refresh()
		return
	elapsed += delta
	if elapsed > 25.0 and not from_menu:
		_finish({"ok": false, "error": "timeout", "phase": session.phase})
		return
	if role == "host":
		var before: String = session.phase
		session.tick(delta)
		if session.phase != before:
			print("COOP host phase ", before, " -> ", session.phase, " reason=", session.start_reason)
			_broadcast()
		if session.phase == "loading" and not sent_loaded:
			sent_loaded = true
			_load_map_then_loaded()
	elif role == "client":
		if auto_ready and sent_join and not sent_ready and not session.seat_of(multiplayer.get_unique_id()).is_empty():
			sent_ready = true
			rpc_id(1, "rpc_ready", true)
		if session.phase == "loading" and not sent_loaded:
			sent_loaded = true
			_load_map_then_loaded()
	if session.phase == "aborted":
		_finish({"ok": true, "role": role, "phase": session.phase,
			"abort_reason": session.abort_reason, "seats": session.seats,
			"map_ready": map_ready_seen})
	if session.phase == "prep":
		_finish({"ok": true, "role": role, "phase": session.phase,
			"map_ready": map_ready_seen,
			"start_reason": session.start_reason, "seats": session.seats,
			"prep_left": session.prep_left, "lobby_left": session.lobby_left, "found_host_ip": found_host_ip})
	_refresh()

func _finish(result: Dictionary) -> void:
	if finished:
		return
	# From the phone menu a lobby/network failure must never look like a crash:
	# keep the lobby + BACK on screen instead of quitting the whole game.
	if from_menu:
		finished = true
		if status_label != null:
			if bool(result.get("ok", false)):
				status_label.text = "CO-OP LOBBY (PRUEBA)"
			else:
				status_label.text = "MULTIPLAYER UNAVAILABLE - TAP BACK"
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
	# Same Angelo GLB (36 bones) as the match; seat character id picks the model.
	for i in 4:
		var body := Node3D.new()
		body.position = Vector3(-3.6 + i * 2.4, 0, 0)
		add_child(body)
		avatars.append(body)
	var layer := CanvasLayer.new()
	add_child(layer)
	feedback = Feedback.new()
	feedback.scope = "coop_lobby"
	add_child(feedback)
	status_label = _label(layer, Vector2(40, 24), 44)
	seats_label = _label(layer, Vector2(40, 90), 30)
	timer_label = _label(layer, Vector2(40, 405), 30)
	_build_character_picker(layer)
	if from_menu:
		host_button = Button.new()
		host_button.text = "HOST"
		host_button.position = Vector2(330, 150)
		host_button.custom_minimum_size = Vector2(240, 64)
		host_button.add_theme_font_size_override("font_size", 30)
		host_button.pressed.connect(_start_host)
		layer.add_child(host_button)
		find_button = Button.new()
		find_button.text = "FIND MATCH"
		find_button.position = Vector2(600, 150)
		find_button.custom_minimum_size = Vector2(280, 64)
		find_button.add_theme_font_size_override("font_size", 30)
		find_button.pressed.connect(_start_find)
		layer.add_child(find_button)
		var back := Button.new()
		back.text = "BACK"
		back.position = Vector2(900, 150)
		back.custom_minimum_size = Vector2(220, 58)
		back.add_theme_font_size_override("font_size", 28)
		back.pressed.connect(func() -> void:
			if discovery != null:
				discovery.close()
				discovery = null
			multiplayer.multiplayer_peer = null
			get_tree().change_scene_to_file("res://menu/title.tscn"))
		layer.add_child(back)

func _build_character_picker(layer: CanvasLayer) -> void:
	var angelo_chars = preload("res://characters/angelo/angelo_characters.gd")
	for i in angelo_chars.ALL_IDS.size():
		var id: String = angelo_chars.ALL_IDS[i]
		var b := Button.new()
		b.text = angelo_chars.NAMES[id]
		b.position = Vector2(20 + (i % 5) * 228, 430 + (i / 5) * 52)
		b.custom_minimum_size = Vector2(218, 46)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_choose_character.bind(id))
		layer.add_child(b)
	var ready_b := Button.new()
	ready_b.text = "READY"
	ready_b.position = Vector2(900, 84)
	ready_b.custom_minimum_size = Vector2(218, 58)
	ready_b.add_theme_font_size_override("font_size", 28)
	ready_b.pressed.connect(_toggle_ready)
	layer.add_child(ready_b)

func _choose_character(id: String) -> void:
	var angelo_chars = preload("res://characters/angelo/angelo_characters.gd")
	my_character = angelo_chars.select(id)
	if role == "host":
		session.set_look(1, my_character, my_preset)
		_broadcast()
	elif role == "client" and multiplayer.multiplayer_peer != null:
		rpc_id(1, "rpc_set_look", my_character, my_preset)
	_refresh()

func _toggle_ready() -> void:
	if role == "host":
		var seat: Dictionary = session.seat_of(1)
		if not seat.is_empty():
			session.set_ready(1, not bool(seat["ready"]))
			_broadcast()
	elif role == "client" and multiplayer.multiplayer_peer != null:
		var seat: Dictionary = session.seat_of(multiplayer.get_unique_id())
		if not seat.is_empty():
			rpc_id(1, "rpc_ready", not bool(seat["ready"]))

func _sync_avatars() -> void:
	var angelo_chars = preload("res://characters/angelo/angelo_characters.gd")
	for i in 4:
		var holder: Node3D = avatars[i]
		holder.visible = i < session.seats.size()
		if i >= session.seats.size():
			continue
		var want := String(session.seats[i]["character"])
		var current: Node = holder.get_child(0) if holder.get_child_count() > 0 else null
		if current != null and String(current.get_meta("character_id", "")) == want:
			continue
		for child in holder.get_children():
			child.queue_free()
		var body: Node3D = angelo_chars.spawn(want)
		if body != null:
			body.rotation.y = PI # face the lobby camera, not away from it
			holder.add_child(body)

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
	status_label.text = lan_status if lan_status != "" else "CO-OP LOBBY (PRUEBA)"
	var lines: Array[String] = []
	for i in 4:
		if i < session.seats.size():
			var s: Dictionary = session.seats[i]
			lines.append("Seat %d: %s  preset %d  %s" % [i + 1, s["character"], int(s["preset"]) + 1, "READY" if bool(s["ready"]) else "not ready"])
		else:
			lines.append("Seat %d: OPEN" % (i + 1))
	_sync_avatars()
	seats_label.text = "\n".join(lines)
	if session.phase == "lobby":
		timer_label.text = "Lobby %ds  •  Wardrobe before Ready" % int(ceil(session.lobby_left))
	elif session.phase == "loading":
		timer_label.text = "LOADING MAP... %ds" % int(ceil(session.loading_left))
	elif session.phase == "prep":
		timer_label.text = "PREP %ds  •  get ready" % int(ceil(session.prep_left))
	else:
		timer_label.text = session.phase.to_upper()

func _capture() -> void:
	# Honest stills: 2 seated + Ready, then loading, then prep. 2 seats open.
	session.join(1, "tactical", 1)
	session.join(2, "military", 2)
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
	var dir := frames_dir if frames_dir != "" else out_path
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir.path_join(name))
