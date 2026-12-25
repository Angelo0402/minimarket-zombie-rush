extends Node
## Campaign co-op (Angelo 2026-12-23): Find Match / room code over the free
## Cloudflare relay, then the REAL campaign scene (open_world.tscn) for
## everyone. No arena. Host phone simulates zombies/doors/tables/Mystery
## Box/money/damage/revive; guests mirror snapshots and send intents.
## This node re-parents to the tree root so it survives the scene change.
const Chars := preload("res://characters/angelo/angelo_characters.gd")
const RELAY := "wss://minimarket-coop-relay-prueba.angelo2231994.workers.dev"
const REVIVE_RANGE := 2.6
const REVIVE_TIME := 2.0
const START_MONEY := 500

var ws := WebSocketPeer.new()
var connected := false
var matched := false
var is_host := false
var my_peer := 0
var room := ""
var status := "FIND MATCH online or enter a private code"
var game: Node3D # campaign root (open_world_root extends main.gd)
var peers := {} # peer -> {pos,yaw,hp,down,money,look,revive,revive_held,node,seat}
var wallets := {} # host only: peer -> int (separate money, Angelo rule)
var seat_seq := 0
var send_t := 0.0
var snap_t := 0.0
var elapsed := 0.0
var revive_held := false
var auto := false
var out_path := ""
var capture_dir := ""
var shots := 0
var kills_seen := 0
var revive_seen := false
var interact_seen := {}
var status_label: Label
var code_edit: LineEdit
var lobby_layer: CanvasLayer
var hud_layer: CanvasLayer
var hud_label: Label
var revive_btn: Button
var rng := RandomNumberGenerator.new()
var campaign_started := false
var last_wave := 1
var mystery_owner := 0
var max_players := 0
var my_look := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	_build_lobby()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--campaign-queue": auto = true; _find_match()
		elif a.begins_with("--campaign-room="): auto = true; _join_code(a.trim_prefix("--campaign-room="))
		elif a.begins_with("--out="): out_path = a.trim_prefix("--out=")
		elif a.begins_with("--capture-dir="): capture_dir = a.trim_prefix("--capture-dir=")
	_refresh()

func _build_lobby() -> void:
	lobby_layer = CanvasLayer.new(); add_child(lobby_layer)
	var bg := ColorRect.new(); bg.color = Color(0.02, 0.035, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT); lobby_layer.add_child(bg)
	var panel := VBoxContainer.new(); panel.position = Vector2(48, 48)
	panel.add_theme_constant_override("separation", 14); lobby_layer.add_child(panel)
	var title := Label.new(); title.text = "CAMPAIGN CO-OP"
	title.add_theme_font_size_override("font_size", 44); panel.add_child(title)
	var sub := Label.new(); sub.text = "Same campaign map. Find Match online or private code."
	sub.add_theme_font_size_override("font_size", 22); panel.add_child(sub)
	status_label = Label.new(); status_label.add_theme_font_size_override("font_size", 24)
	panel.add_child(status_label)
	for spec in [["FIND MATCH ONLINE", _find_match], ["CREATE CODE", _create_code]]:
		var btn := Button.new(); btn.text = spec[0]
		btn.custom_minimum_size = Vector2(380, 64)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(spec[1]); panel.add_child(btn)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	code_edit = LineEdit.new(); code_edit.placeholder_text = "CODE"; code_edit.max_length = 6
	code_edit.custom_minimum_size = Vector2(180, 64)
	code_edit.add_theme_font_size_override("font_size", 26); row.add_child(code_edit)
	var join := Button.new(); join.text = "JOIN"; join.custom_minimum_size = Vector2(160, 64)
	join.add_theme_font_size_override("font_size", 26)
	join.pressed.connect(func(): _join_code(code_edit.text.strip_edges().to_upper()))
	row.add_child(join)
	var back := Button.new(); back.text = "BACK"; back.custom_minimum_size = Vector2(180, 56)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://menu/title.tscn"))
	panel.add_child(back)

func _build_hud() -> void:
	if hud_layer != null: return
	hud_layer = CanvasLayer.new(); hud_layer.layer = 20; add_child(hud_layer)
	hud_label = Label.new(); hud_label.position = Vector2(24, 58)
	hud_label.add_theme_font_size_override("font_size", 15)
	hud_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud_label.add_theme_constant_override("shadow_offset_x", 2)
	hud_label.add_theme_constant_override("shadow_offset_y", 2)
	hud_layer.add_child(hud_label)
	revive_btn = Button.new(); revive_btn.text = "HOLD REVIVE"
	revive_btn.custom_minimum_size = Vector2(190, 84)
	revive_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	revive_btn.offset_left = -430; revive_btn.offset_top = -300
	revive_btn.offset_right = -240; revive_btn.offset_bottom = -216
	revive_btn.add_theme_font_size_override("font_size", 24)
	revive_btn.button_down.connect(func(): revive_held = true)
	revive_btn.button_up.connect(func(): revive_held = false)
	revive_btn.hide(); hud_layer.add_child(revive_btn)

func _find_match() -> void: _connect(RELAY + "/queue", "Finding match online...")
func _create_code() -> void:
	var chars := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; var code := ""
	for i in 6: code += chars[rng.randi_range(0, chars.length() - 1)]
	_join_code(code)
func _join_code(code: String) -> void:
	if code.length() != 6: status = "Enter a 6-character code"; _refresh(); return
	_connect(RELAY + "/room/" + code, "Joining room " + code + "...")
func _connect(url: String, msg: String) -> void:
	ws = WebSocketPeer.new(); status = msg
	var err := ws.connect_to_url(url)
	if err != OK: status = "CONNECT FAILED %d" % err
	else: connected = true
	_refresh()
func _send(d: Dictionary) -> void:
	if connected and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(d))

func _start_campaign() -> void:
	if campaign_started: return
	campaign_started = true
	get_tree().set_meta("coop_campaign_role", "host" if is_host else "guest")
	get_tree().set_meta("coop_campaign_peer", my_peer)
	# Survive scene change: move to tree root, outside current scene.
	# Deferred: reparenting mid-message left the node outside the tree.
	call_deferred("_enter_campaign")

func _enter_campaign() -> void:
	# Campaign runs as a child of this controller scene: no scene change,
	# transport survives, restart = re-instantiate. Solo Play untouched.
	if is_instance_valid(lobby_layer): lobby_layer.hide()
	_build_hud()
	var packed := load("res://open_world.tscn") as PackedScene
	var scene := packed.instantiate()
	add_child(scene)
	game = null
	_attach_game()

func _attach_game() -> bool:
	if not is_inside_tree(): return false
	if is_instance_valid(game): return true
	var scene: Node = null
	for child in get_children():
		if child.has_method("coop_is_host"): scene = child; break
	if scene == null:
		scene = get_tree().current_scene
	if scene == null or not scene.has_method("coop_is_host"): return false
	game = scene
	game.coop_role = "host" if is_host else "guest"
	game.coop_peer = my_peer
	if not game.coop_remote_hurt.is_connected(_on_remote_hurt):
		game.coop_remote_hurt.connect(_on_remote_hurt)
		game.coop_interact_request.connect(_on_interact_request)
		game.coop_shot_request.connect(_guest_shot)
		game.coop_credit.connect(_on_credit)
	# Seat offset so partners do not spawn inside each other.
	var seat := 0 if is_host else 1
	if peers.has(my_peer): seat = int(peers[my_peer].get("seat", seat))
	if is_instance_valid(game.player):
		game.player.position += Vector3(float(seat) * 1.3, 0, float(seat) * 0.4)
	if is_host:
		wallets[my_peer] = START_MONEY
		game.money = START_MONEY
	my_look = Chars.selected_id()
	_ensure_peer(my_peer, my_look)
	peers[my_peer].seat = seat
	_send({"t": "hello", "look": my_look, "campaign": true})
	status = ("HOST campaign room " + room) if is_host else ("JOINED campaign room " + room)
	print("CAMPAIGN_COOP attached campaign host=", is_host, " peer=", my_peer)
	return true

func _ensure_peer(peer: int, look: String) -> void:
	if peers.has(peer): return
	peers[peer] = {"pos": Vector3(0, 0, 16.1), "yaw": 0.0, "hp": 100, "down": false,
		"money": START_MONEY, "look": look, "revive": 0.0, "revive_held": false,
		"node": null, "seat": seat_seq}
	seat_seq += 1
	if is_host and not wallets.has(peer): wallets[peer] = START_MONEY

func _process(delta: float) -> void:
	elapsed += delta
	if connected:
		ws.poll()
		while ws.get_available_packet_count() > 0:
			var parsed = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(parsed) == TYPE_DICTIONARY: _on_msg(parsed)
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED and matched:
			status = "DISCONNECTED"; matched = false
	if campaign_started and _attach_game():
		_tick_campaign(delta)
	if auto: _auto(delta)
	_refresh()

func _tick_campaign(delta: float) -> void:
	# Local peer state mirrors the real campaign player.
	_ensure_peer(my_peer, my_look if my_look != "" else Chars.selected_id())
	var me: Dictionary = peers[my_peer]
	if is_instance_valid(game.player):
		me.pos = game.player.position
		me.yaw = game.yaw
	me.hp = game.health
	me.down = game.coop_down
	me.money = game.money
	var moving := false
	if is_instance_valid(game.player):
		moving = game.movement_input().length() > 0.22
	me.revive_held = (revive_held or Input.is_physical_key_pressed(KEY_F)) and not moving and not game.coop_down
	peers[my_peer] = me
	max_players = maxi(max_players, peers.size())
	# Remote avatars + host target table.
	var targets := {}
	for peer in peers:
		if peer == my_peer: continue
		var p: Dictionary = peers[peer]
		targets[peer] = {"pos": p.pos, "hp": p.hp, "down": p.down}
		_update_avatar(peer, delta)
	if is_host: game.coop_remote_players = targets
	# Guest zombie replicas interpolate toward host positions.
	if not is_host:
		for actor in game.wave_actors:
			if not is_instance_valid(actor) or not actor.has_meta("net_pos"): continue
			var target: Vector3 = actor.get_meta("net_pos")
			var before: Vector3 = actor.position
			actor.position = actor.position.lerp(target, clampf(delta * 10.0, 0.0, 1.0))
			var speed := before.distance_to(actor.position) / maxf(delta, 0.001)
			actor.rotation.y = lerp_angle(actor.rotation.y, float(actor.get_meta("net_yaw", actor.rotation.y)), clampf(delta * 10.0, 0.0, 1.0))
			game.pose_zombie(actor, String(actor.get_meta("kind", "walker")),
				clampf(speed * 0.55, 0.0, 1.0), float(actor.get_meta("attack", -1.0)),
				float(actor.get_meta("recoil", 0.0)), delta)
	if is_host:
		_host_revive(delta)
		_host_pickups()
	send_t -= delta
	if matched and send_t <= 0.0:
		send_t = 0.08
		_send({"t": "state", "pos": _v(me.pos), "yaw": me.yaw,
			"revive_held": bool(me.revive_held), "look": my_look if my_look != "" else Chars.selected_id()})
	snap_t -= delta
	if is_host and matched and snap_t <= 0.0:
		snap_t = 0.10
		_send_snapshot()
	_update_hud()

func _update_avatar(peer: int, _delta: float) -> void:
	var p: Dictionary = peers[peer]
	var want_look := String(p.get("look", Chars.DEFAULT_ID))
	if is_instance_valid(p.node) and String(p.node.get_meta("character_id", "")) != want_look:
		# Look arrived after first spawn (peer_joined race): identity must
		# match lobby, never lock to the placeholder look.
		p.node.queue_free(); p.node = null; peers[peer] = p
	if not is_instance_valid(p.node):
		var node: Node3D = Chars.spawn(want_look)
		if node == null:
			if not bool(p.get("look_fail_logged", false)):
				push_error("Campaign co-op remote Operator failed to load: " + want_look)
				p.look_fail_logged = true; peers[peer] = p
			return
		node.name = "CoopRemote_%d" % peer
		node.position = p.pos
		node.rotation.y = float(p.yaw)
		game.add_child(node)
		p.node = node
		peers[peer] = p
	var node: Node3D = p.node
	var before: Vector3 = node.position
	node.position = node.position.lerp(p.pos, 0.35) if before.distance_to(p.pos) < 6.0 else p.pos
	var yaw_before := node.rotation.y
	node.rotation.y = lerp_angle(node.rotation.y, float(p.yaw), 0.35)
	var yaw_delta := wrapf(node.rotation.y - yaw_before, -PI, PI)
	if bool(p.down):
		Chars.play(node, "downed_idle", 0.15)
	elif before.distance_to(node.position) > 0.012:
		var travel := node.position - before
		var spd := travel.length() / maxf(_delta, 0.001)
		var local := Basis(Vector3.UP, -node.rotation.y) * travel
		var strafing := absf(local.x) > absf(local.z) and spd > 0.35
		Chars.drive(node, spd, strafing, false, false, false, false, signf(local.x), _delta, signf(local.z) if absf(local.z) > 0.02 else 1.0)
		Chars.apply_step_bob(node)
	else:
		var turn_axis := signf(yaw_delta) if absf(yaw_delta) > 0.04 else 0.0
		Chars.drive(node, 0.0, false, false, false, false, false, 0.0, _delta, 1.0, turn_axis)

func _host_revive(delta: float) -> void:
	for peer in peers:
		var p: Dictionary = peers[peer]
		if not bool(p.down):
			p.revive = 0.0; peers[peer] = p; continue
		var held := false
		for other in peers:
			if other == peer: continue
			var o: Dictionary = peers[other]
			if bool(o.down) or not bool(o.get("revive_held", false)): continue
			if (o.pos as Vector3).distance_to(p.pos) <= REVIVE_RANGE:
				held = true
		p.revive = clampf(float(p.revive) + (delta if held else -delta * 1.4), 0.0, REVIVE_TIME)
		if float(p.revive) >= REVIVE_TIME:
			p.down = false; p.hp = 50; p.revive = 0.0; revive_seen = true
			if peer == my_peer: game.coop_apply_health(50, false)
			_send({"t": "revived", "peer": peer, "hp": 50})
		peers[peer] = p
	# Wipe: everyone down -> host restarts the campaign for the room.
	var any_up := false
	for peer in peers: if not bool(peers[peer].down): any_up = true
	if peers.size() >= 2 and not any_up:
		_send({"t": "restart"})
		_restart_local()

func _restart_local() -> void:
	for peer in peers:
		peers[peer].hp = 100; peers[peer].down = false; peers[peer].revive = 0.0
		if is_instance_valid(peers[peer].node): peers[peer].node.queue_free()
		peers[peer].node = null
	if is_host:
		for peer in wallets: wallets[peer] = START_MONEY
	if is_instance_valid(game): game.queue_free()
	game = null
	call_deferred("_enter_campaign")

func _host_pickups() -> void:
	# Ammo drops: guest walking over one refills guest, drop leaves for all.
	for i in range(game.ammo_drops.size() - 1, -1, -1):
		var drop: Node3D = game.ammo_drops[i]
		if not is_instance_valid(drop): continue
		for peer in peers:
			if peer == my_peer or bool(peers[peer].down): continue
			if drop.position.distance_to(peers[peer].pos) < 1.25:
				_send({"t": "grant_ammo", "peer": peer})
				drop.queue_free(); game.ammo_drops.remove_at(i)
				break

func _interactables() -> Dictionary:
	var out := {"windows": [], "mystery": {}, "door_open": false}
	for w in game.d1_windows:
		if is_instance_valid(w):
			out.windows.append({"id": "window:" + String(w.name), "boards": int(w.boards)})
	if is_instance_valid(game.mystery_box):
		var b = game.mystery_box
		out.mystery = {"state": String(b.state), "key": String(b.reward_key),
			"tier": String(b.rarity), "idx": int(b.reward_index), "owner": mystery_owner}
	var gate = game.get("service_gate")
	if is_instance_valid(gate): out.door_open = bool(gate.purchased)
	return out

func _send_snapshot() -> void:
	wallets[my_peer] = game.money
	var plist := []
	for peer in peers:
		var p: Dictionary = peers[peer]
		plist.append({"peer": peer, "pos": _v(p.pos), "yaw": p.yaw, "hp": int(p.hp),
			"down": bool(p.down), "money": int(wallets.get(peer, START_MONEY)),
			"look": String(p.look), "revive": snappedf(float(p.revive), 0.05),
			"seat": int(p.get("seat", 0))})
	var zlist := []
	for actor in game.wave_actors:
		if not is_instance_valid(actor): continue
		if not actor.has_meta("net_id"):
			actor.set_meta("net_id", game.coop_next_zombie_id); game.coop_next_zombie_id += 1
		zlist.append({"id": int(actor.get_meta("net_id")), "kind": String(actor.get_meta("kind", "walker")),
			"pos": _v(actor.position), "yaw": actor.rotation.y,
			"hp": int(actor.get_meta("hp", 1)), "attack": float(actor.get_meta("attack", -1.0)),
			"recoil": float(actor.get_meta("recoil", 0.0))})
	_send({"t": "snap", "wave": game.wave, "queue": game.wave_queue.size(),
		"players": plist, "zombies": zlist, "world": _interactables()})

func _apply_snapshot(m: Dictionary) -> void:
	game.wave = int(m.get("wave", game.wave))
	if game.wave != last_wave:
		last_wave = game.wave
		game.announce("ROUND %d" % game.wave)
	for item in m.get("players", []):
		var peer := int(item.peer)
		_ensure_peer(peer, String(item.get("look", Chars.DEFAULT_ID)))
		var p: Dictionary = peers[peer]
		if peer != my_peer:
			p.pos = _from_v(item.pos); p.yaw = float(item.yaw)
		p.hp = int(item.hp); p.down = bool(item.down); p.money = int(item.money)
		p.look = String(item.get("look", p.look)); p.revive = float(item.get("revive", 0.0))
		p.seat = int(item.get("seat", p.get("seat", 0)))
		peers[peer] = p
		if peer == my_peer:
			game.money = int(item.money)
			if int(item.hp) != game.health or bool(item.down) != game.coop_down:
				game.coop_apply_health(int(item.hp), bool(item.down))
	# Zombies: spawn/kill/update replicas with real campaign models.
	var seen := {}
	for item in m.get("zombies", []):
		var id := int(item.id); seen[id] = true
		var actor: Node3D = null
		for a in game.wave_actors:
			if is_instance_valid(a) and int(a.get_meta("net_id", -1)) == id: actor = a; break
		if actor == null:
			actor = game.coop_spawn_replica(String(item.kind), _from_v(item.pos), id, int(item.hp))
		if actor != null:
			actor.set_meta("net_pos", _from_v(item.pos))
			actor.set_meta("net_yaw", float(item.yaw))
			actor.set_meta("hp", int(item.hp))
			actor.set_meta("attack", float(item.get("attack", -1.0)))
			actor.set_meta("recoil", float(item.get("recoil", 0.0)))
	for a in game.wave_actors.duplicate():
		if is_instance_valid(a) and not seen.has(int(a.get_meta("net_id", -2))):
			kills_seen += 1
			game.coop_kill_replica(a)
	_apply_world(m.get("world", {}))
	game.refresh()

func _apply_world(world: Dictionary) -> void:
	for item in world.get("windows", []):
		for w in game.d1_windows:
			if is_instance_valid(w) and "window:" + String(w.name) == String(item.id):
				if int(w.boards) != int(item.boards): w.coop_apply_boards(int(item.boards))
	var mys: Dictionary = world.get("mystery", {})
	if not mys.is_empty() and is_instance_valid(game.mystery_box):
		var b = game.mystery_box
		if String(b.state) != String(mys.state) or String(b.reward_key) != String(mys.key):
			b.coop_apply_state(String(mys.state), String(mys.key), String(mys.tier), int(mys.idx))
	var gate = game.get("service_gate")
	if bool(world.get("door_open", false)) and is_instance_valid(gate) and not bool(gate.purchased):
		gate.coop_apply_open()

# --- host authority callbacks from main.gd ---
func _on_remote_hurt(peer: int, damage: int, _attacker: Vector3) -> void:
	if not is_host or not peers.has(peer): return
	var p: Dictionary = peers[peer]
	if bool(p.down): return
	p.hp = maxi(0, int(p.hp) - damage)
	if int(p.hp) <= 0: p.down = true; p.revive = 0.0
	peers[peer] = p
	_send({"t": "hurt", "peer": peer, "hp": p.hp, "down": p.down})

func _on_credit(peer: int, amount: int, _reason: String) -> void:
	if not is_host: return
	wallets[peer] = int(wallets.get(peer, START_MONEY)) + amount
	if peers.has(peer): peers[peer].money = wallets[peer]
	interact_seen["credit"] = true

func _guest_shot(origin: Vector3, dir: Vector3, weapon: String, damage: int) -> void:
	shots += 1
	_send({"t": "shot", "origin": _v(origin), "dir": _v(dir), "weapon": weapon, "damage": damage})

func _on_interact_request(id: String) -> void:
	if is_host: return
	_send({"t": "interact", "id": id})

func _peer_pos(peer: int) -> Vector3:
	return peers[peer].pos if peers.has(peer) else Vector3.INF

func _host_interact(peer: int, id: String) -> void:
	if not peers.has(peer) or bool(peers[peer].down): return
	var pos := _peer_pos(peer)
	interact_seen[id] = true
	if id.begins_with("window:"):
		for w in game.d1_windows:
			if is_instance_valid(w) and "window:" + String(w.name) == id:
				if pos.distance_to(w.center_site) < 2.4 and int(w.boards) < int(w.MAX_BOARDS) and not bool(w.crossing):
					w.repair(peer) # pays $10 via coop_credit, host state syncs in snap
				return
	elif id == "mystery:d1":
		_host_mystery(peer, pos)
	elif id == "door:north_service":
		var gate = game.get("service_gate")
		if is_instance_valid(gate) and not bool(gate.purchased) and int(wallets.get(peer, 0)) >= 40 \
				and pos.x >= -8.16 and pos.x <= -6.73 and absf(pos.z - 90.25) <= 1.4:
			wallets[peer] = int(wallets[peer]) - 40
			gate.coop_apply_open()
	elif id.begins_with("buy:"):
		var key := id.trim_prefix("buy:")
		var cost := int(game.Arsenal.profile(key).get("price", game.SHOP_COSTS.get(key, 0)))
		if cost > 0 and int(wallets.get(peer, 0)) >= cost:
			wallets[peer] = int(wallets[peer]) - cost
			_send({"t": "grant_buy", "peer": peer, "key": key})
	elif id == "armor:d1":
		if int(wallets.get(peer, 0)) >= 30:
			wallets[peer] = int(wallets[peer]) - 30
			_send({"t": "grant_armor", "peer": peer})
	elif id == "garage:d1":
		if int(wallets.get(peer, 0)) >= 50:
			wallets[peer] = int(wallets[peer]) - 50
			_send({"t": "grant_garage", "peer": peer})

func _host_mystery(peer: int, pos: Vector3) -> void:
	var b = game.mystery_box
	if not is_instance_valid(b): return
	if pos.distance_to(Vector3(-2.40, 0, -8.35)) > 2.6: return
	if String(b.state) == "reveal" and mystery_owner == peer:
		_send({"t": "grant_mystery", "peer": peer, "key": String(b.reward_key), "tier": String(b.rarity)})
		b.coop_apply_state("closing", String(b.reward_key), String(b.rarity), int(b.reward_index))
		mystery_owner = 0
		return
	if String(b.state) != "closed": return
	if int(wallets.get(peer, 0)) < 30: return
	wallets[peer] = int(wallets[peer]) - 30
	var ticket := rng.randi_range(1, 10000)
	var picked: int = b.reward_slot(ticket)
	mystery_owner = peer
	b.roll_count += 1
	b.coop_apply_state("rolling", String(b.KEYS[picked]),
		String(b.TIERS[b.tier_index(ticket)]), picked)

func _host_shot(peer: int, m: Dictionary) -> void:
	if not peers.has(peer) or bool(peers[peer].down): return
	var origin := _from_v(m.get("origin", []))
	var dir := _from_v(m.get("dir", []))
	# Validate against host-known peer position: no teleport shots.
	if origin.distance_to(_peer_pos(peer) + Vector3.UP) > 3.0: return
	if dir.length_squared() < 0.01: return
	dir = dir.normalized()
	var contact: Dictionary = game.nearest_contact(origin, origin + dir * 31.0)
	_send({"t": "shot_fx", "peer": peer, "origin": _v(origin), "point": _v(contact.point)})
	if int(contact.kind) == 2 and is_instance_valid(contact.actor):
		var damage := clampi(int(m.get("damage", 1)), 1, 5)
		var before: int = game.wave_actors.size()
		game.hit_wave_enemy(contact.actor, contact.point, damage, dir,
			String(m.get("weapon", "pistol")), peer)
		if game.wave_actors.size() < before: kills_seen += 1

func _on_msg(m: Dictionary) -> void:
	match String(m.get("t", "")):
		"queued":
			my_peer = int(m.peer); status = "In queue... waiting for player"
		"matched":
			my_peer = int(m.peer); is_host = bool(m.host); room = String(m.room); matched = true
			print("CAMPAIGN_COOP matched peer=", my_peer, " host=", is_host, " room=", room)
			_ensure_peer(my_peer, my_look if my_look != "" else Chars.selected_id())
			peers[my_peer].seat = 0 if is_host else 1
			_start_campaign()
		"peer_joined":
			_ensure_peer(int(m.peer), Chars.DEFAULT_ID)
			_send({"t": "hello", "look": Chars.selected_id(), "campaign": true})
			if is_host: _send_snapshot()
		"hello", "state":
			var peer := int(m.get("from", 0))
			if peer <= 0 or peer == my_peer: return
			_ensure_peer(peer, String(m.get("look", Chars.DEFAULT_ID)))
			var p: Dictionary = peers[peer]
			if m.has("pos"): p.pos = _from_v(m.pos)
			if m.has("yaw"): p.yaw = float(m.yaw)
			if m.has("look"): p.look = String(m.look)
			if m.has("revive_held"): p.revive_held = bool(m.revive_held)
			peers[peer] = p
			if is_host and String(m.t) == "hello": _send_snapshot()
		"interact":
			if is_host: _host_interact(int(m.get("from", 0)), String(m.id))
		"shot":
			if is_host: _host_shot(int(m.get("from", 0)), m)
		"snap":
			if not is_host and is_instance_valid(game): _apply_snapshot(m)
		"hurt":
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.coop_apply_health(int(m.hp), bool(m.down))
		"revived":
			revive_seen = true
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.coop_apply_health(int(m.hp), false)
		"grant_buy":
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.coop_grant_apply = true; game.buy_upgrade(String(m.key)); game.coop_grant_apply = false
				interact_seen["buy"] = true
		"grant_armor":
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.coop_grant_apply = true; game.buy_solo_armor(); game.coop_grant_apply = false
		"grant_garage":
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.coop_grant_apply = true; game.buy_garage_upgrade(); game.coop_grant_apply = false
		"grant_mystery":
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.claim_mystery_weapon(String(m.key), String(m.tier))
				interact_seen["mystery"] = true
		"grant_ammo":
			if int(m.peer) == my_peer and is_instance_valid(game):
				game.refill_owned_ammo()
		"shot_fx":
			if is_instance_valid(game):
				game.impact_pixels(_from_v(m.get("point", [])), false)
		"restart":
			if not is_host: _restart_local()
		"peer_left":
			var left := int(m.get("peer", m.get("from", 0)))
			if peers.has(left):
				if is_instance_valid(peers[left].node): peers[left].node.queue_free()
				peers.erase(left)
			status = "Player left"
		"error":
			status = "ERROR " + String(m.get("reason", ""))
	_refresh()

func _update_hud() -> void:
	if hud_label == null or not is_instance_valid(game): return
	var down_txt := ""
	for peer in peers:
		if bool(peers[peer].down):
			down_txt = "  DOWN %d%%" % int(float(peers[peer].revive) / REVIVE_TIME * 100.0)
	# Clean HUD: wave already shown by main HUD; only surface DOWN state here.
	hud_label.text = down_txt.strip_edges()
	hud_label.visible = down_txt != ""
	var show_revive := false
	for peer in peers:
		if peer != my_peer and bool(peers[peer].down) and not game.coop_down:
			if (peers[peer].pos as Vector3).distance_to(game.player.position) <= REVIVE_RANGE + 0.6:
				show_revive = true
	revive_btn.visible = show_revive

func _auto(delta: float) -> void:
	# Two-instance proof driver: real campaign, scripted walk/fire/interact.
	if is_instance_valid(game) and matched:
		if elapsed > 3.0 and elapsed < 9.0 and is_instance_valid(game.player):
			game.yaw = sin(elapsed * 0.6) * 0.9
			game.stick = Vector2(0, -0.85)
		elif elapsed >= 9.0:
			game.stick = Vector2.ZERO
		if elapsed > 5.0 and int(elapsed * 2) != int((elapsed - delta) * 2):
			shots += 1
			game.fire()
		if is_host and elapsed > 6.0 and not revive_seen:
			for peer in peers:
				if peer != my_peer and not bool(peers[peer].down):
					peers[peer].pos = game.player.position + Vector3(1.2, 0, 0)
					_on_remote_hurt(peer, 999, game.player.position)
			revive_held = true
		if not is_host and elapsed > 8.0 and not interact_seen.has("sent"):
			interact_seen["sent"] = true
			_send({"t": "interact", "id": "buy:smg"})
	if capture_dir != "" and is_instance_valid(game) and int(elapsed * 4) != int((elapsed - delta) * 4):
		DirAccess.make_dir_recursive_absolute(capture_dir)
		var img := get_viewport().get_texture().get_image()
		img.save_png(capture_dir + "/frame_%03d.png" % int(elapsed * 4))
	if elapsed > 16.0 and out_path != "":
		var me: Dictionary = peers.get(my_peer, {})
		var result := {"ok": matched and max_players >= 2 and is_instance_valid(game),
			"host": is_host, "peer": my_peer, "room": room, "players": max_players,
			"campaign": is_instance_valid(game) and game.is_open_world_run(),
			"wave": game.wave if is_instance_valid(game) else 0,
			"zombies": game.wave_actors.size() if is_instance_valid(game) else 0,
			"money": int(me.get("money", 0)), "hp": int(me.get("hp", 0)),
			"down": bool(me.get("down", false)), "shots": shots,
			"kills_seen": kills_seen, "revive_seen": revive_seen,
			"interact": interact_seen, "status": status}
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(result)); f.close()
		print("CAMPAIGN_COOP_RESULT ", JSON.stringify(result))
		get_tree().quit(0 if bool(result.ok) else 1)

func _refresh() -> void:
	if status_label != null and is_instance_valid(status_label):
		status_label.text = status + ("  •  ROOM " + room if room != "" else "")

func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
func _from_v(a) -> Vector3:
	if typeof(a) == TYPE_ARRAY and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO
