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
var avatar_keys: Array = []
var look_label: Label
var lobby_time := 0.0
var map_loading := false
var map_ready_seen := false
var drop_mode := "" # "" | "client" | "host" (test driver)
var from_menu := false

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
	var look_cfg := ConfigFile.new()
	if look_cfg.load("user://coop_look.cfg") == OK:
		var saved_char := String(look_cfg.get_value("look", "character", my_character))
		var saved_preset := int(look_cfg.get_value("look", "preset", my_preset))
		if Presets.valid(saved_char, saved_preset):
			my_character = saved_char
			my_preset = saved_preset
	session = Session.new(lobby_seconds, prep_seconds)
	_build_room()
	if role == "host":
		session.join(1, my_character, my_preset)
		var peer := WebSocketMultiplayerPeer.new()
		var err := peer.create_server(PORT)
		if err != OK:
			_finish({"ok": false, "error": "create_server %d" % err})
			return
		multiplayer.multiplayer_peer = peer
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	elif role == "client":
		if my_character == "hero_a":
			my_character = "hero_b"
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
func rpc_look(character: String, preset: int) -> void:
	if role != "host":
		return
	session.set_look(multiplayer.get_remote_sender_id(), character, preset)
	_broadcast()

func _cycle_look(character_step: int, preset_step: int) -> void:
	# Wardrobe before Ready (session locks look while Ready).
	var ci := Presets.CHARACTERS.find(my_character)
	my_character = Presets.CHARACTERS[posmod(ci + character_step, Presets.CHARACTERS.size())]
	my_preset = posmod(my_preset + preset_step, 5)
	var cfg := ConfigFile.new()
	cfg.set_value("look", "character", my_character)
	cfg.set_value("look", "preset", my_preset)
	cfg.save("user://coop_look.cfg")
	if role == "host":
		session.set_look(1, my_character, my_preset)
		_broadcast()
	elif role == "client":
		rpc_id(1, "rpc_look", my_character, my_preset)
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
	lobby_time += delta
	for i in avatars.size():
		if is_instance_valid(avatars[i]) and avatars[i].visible:
			var ready: bool = i < session.seats.size() and bool(session.seats[i]["ready"])
			Presets.pose(avatars[i], lobby_time, ready)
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
	status_label = _label(layer, Vector2(40, 20), 42)
	seats_label = _label(layer, Vector2(40, 78), 27)
	timer_label = _label(layer, Vector2(40, 452), 32)
	look_label = _label(layer, Vector2(40, 500), 30)
	# Wardrobe controls: character + 5 presets, before Ready.
	var row := HBoxContainer.new()
	row.position = Vector2(40, 548)
	row.add_theme_constant_override("separation", 12)
	layer.add_child(row)
	for spec in [["< HERO", -1, 0], ["HERO >", 1, 0], ["< OUTFIT", 0, -1], ["OUTFIT >", 0, 1]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(168, 58)
		b.add_theme_font_size_override("font_size", 25)
		b.pressed.connect(_cycle_look.bind(spec[1], spec[2]))
		row.add_child(b)
	if from_menu:
		var back := Button.new()
		back.text = "BACK"
		back.position = Vector2(40, 622)
		back.custom_minimum_size = Vector2(220, 58)
		back.add_theme_font_size_override("font_size", 27)
		back.pressed.connect(func() -> void:
			multiplayer.multiplayer_peer = null
			get_tree().change_scene_to_file("res://menu/title.tscn"))
		layer.add_child(back)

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
	if look_label != null:
		var data: Array = Presets.preset_data(my_character, my_preset)
		look_label.text = "WARDROBE: %s  •  outfit %d/5 %s" % [Presets.NAMES.get(my_character, my_character), my_preset + 1, data[0]]
	var lines: Array[String] = []
	for i in 4:
		if i < session.seats.size():
			var s: Dictionary = session.seats[i]
			lines.append("Seat %d: %s  preset %d  %s" % [i + 1, s["character"], int(s["preset"]) + 1, "READY" if bool(s["ready"]) else "not ready"])
		else:
			lines.append("Seat %d: OPEN" % (i + 1))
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
