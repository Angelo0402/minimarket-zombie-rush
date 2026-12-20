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
var feedback: CanvasLayer
const PORT := 24567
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
var status_label: Label
var seats_label: Label
var timer_label: Label
var avatars: Array = []
var map_loading := false
var map_ready_seen := false
var drop_mode := "" # "" | "client" | "host" (test driver)
var from_menu := false # true when opened from title MULTIPLAYER (PRUEBA)
var back_button: Button
var note_label: Label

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
		role = "host"
		get_tree().remove_meta("coop_from_menu")
	session = Session.new(lobby_seconds, prep_seconds)
	_build_room()
	if role == "host":
		my_character = "hero_a"
		my_preset = 1
		session.join(1, my_character, my_preset)
		var peer := WebSocketMultiplayerPeer.new()
		var err := peer.create_server(PORT)
		if err != OK:
			_finish({"ok": false, "error": "create_server %d" % err})
			return
		multiplayer.multiplayer_peer = peer
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	elif role == "client":
		my_character = "hero_b"
		my_preset = 2
		# Find Match (local proof): directory returns the open session;
		# the player never types a code or IP.
		var peer := WebSocketMultiplayerPeer.new()
		var err := peer.create_client("ws://127.0.0.1:%d" % PORT)
		if err != OK:
			_finish({"ok": false, "error": "create_client %d" % err})
			return
		multiplayer.multiplayer_peer = peer
		multiplayer.connected_to_server.connect(_on_connected)
		multiplayer.server_disconnected.connect(_on_server_disconnected)
		multiplayer.connection_failed.connect(func() -> void: print("COOP client connection_failed"))
	else:
		_capture()
	_refresh()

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
	if reason == "":
		# Host readies once a second player is seated (test driver).
		session.set_ready(1, true)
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
	else:
		if sent_join and not sent_ready and not session.seat_of(multiplayer.get_unique_id()).is_empty():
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
			"prep_left": session.prep_left, "lobby_left": session.lobby_left})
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
	if from_menu:
		note_label = _label(layer, Vector2(40, 545), 24)
		note_label.text = "HOST PRUEBA: esperando jugador. Find Match entre redes aun no activo."
		back_button = Button.new()
		back_button.text = "BACK"
		back_button.position = Vector2(40, 610)
		back_button.custom_minimum_size = Vector2(220, 64)
		back_button.add_theme_font_size_override("font_size", 28)
		back_button.pressed.connect(_back_to_title)
		layer.add_child(back_button)
		back_button.grab_focus()

func _back_to_title() -> void:
	# Clear the peer so solo PLAY after BACK starts with no network state.
	multiplayer.multiplayer_peer = null
	get_tree().change_scene_to_file("res://menu/title.tscn")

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
	status_label.text = "FIND MATCH  •  CO-OP LOBBY (PRUEBA)"
	var lines: Array[String] = []
	for i in 4:
		if i < session.seats.size():
			var s: Dictionary = session.seats[i]
			lines.append("Seat %d: %s  preset %d  %s" % [i + 1, s["character"], int(s["preset"]) + 1, "READY" if bool(s["ready"]) else "not ready"])
		else:
			lines.append("Seat %d: OPEN" % (i + 1))
		avatars[i].visible = i < session.seats.size()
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
