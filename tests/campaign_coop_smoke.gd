extends SceneTree
## Campaign co-op seam smoke: real open_world scene, host authority logic,
## guest replica snapshot, separate money, revive, interact validation.
## No relay needed (transport proven by two-instance run).
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fails: Array[String] = []
	# Host campaign
	set_meta("coop_campaign_role", "host")
	set_meta("coop_campaign_peer", 1)
	var packed := load("res://open_world.tscn") as PackedScene
	var host = packed.instantiate()
	root.add_child(host)
	await process_frame
	await process_frame
	if not host.coop_is_host(): fails.append("host role")
	if not host.is_open_world_run(): fails.append("campaign scene")
	if host.money != 500: fails.append("host start money %d" % host.money)
	if host.wave_actors.is_empty(): fails.append("host zombies spawned")
	# Avatar identity gate (Angelo: no blocky, Operator 1.63 lobby=game)
	var host_look := String(host.player.get_meta("angelo_character_id", ""))
	if not host_look.begins_with("operator_"): fails.append("host avatar not Operator: " + host_look)
	var procedural := 0
	for n in host.player.find_children("*", "MeshInstance3D", true, false):
		var held := false; var up: Node = n
		while up != null and up != host.player:
			if up.has_meta("held_item"): held = true; break
			up = up.get_parent()
		if n.mesh is BoxMesh and not held and not host.player.get_meta("angelo_character").is_ancestor_of(n): procedural += 1
	if procedural > 0: fails.append("host procedural blocky meshes %d" % procedural)
	var zid_ok := true
	for a in host.wave_actors:
		if int(a.get_meta("net_id", 0)) <= 0: zid_ok = false
	if not zid_ok: fails.append("zombie net_id")
	# Controller host logic without transport
	var ctrl = load("res://coop/campaign_coop.gd").new()
	root.add_child(ctrl)
	await process_frame
	ctrl.is_host = true; ctrl.my_peer = 1; ctrl.matched = true; ctrl.room = "TEST12"
	ctrl.game = host
	host.coop_credit.connect(ctrl._on_credit)
	ctrl._ensure_peer(1, "operator_sand")
	ctrl._ensure_peer(2, "operator_black")
	ctrl.peers[1].pos = host.player.position
	ctrl.peers[2].pos = host.player.position + Vector3(1.2, 0, 0)
	ctrl.wallets[1] = 500; ctrl.wallets[2] = 500
	ctrl._update_avatar(2, 0.016)
	var remote_node = ctrl.peers[2].node
	if not is_instance_valid(remote_node) or String(remote_node.get_meta("character_id", "")) != "operator_black":
		fails.append("remote avatar identity")
	ctrl.peers[2].look = "operator_street"
	ctrl._update_avatar(2, 0.016)
	await process_frame
	remote_node = ctrl.peers[2].node
	if not is_instance_valid(remote_node) or String(remote_node.get_meta("character_id", "")) != "operator_street":
		fails.append("remote look respawn")
	# Remote hurt -> down -> revive held by host
	ctrl._on_remote_hurt(2, 999, host.player.position)
	if not bool(ctrl.peers[2].down): fails.append("guest down")
	ctrl.peers[1].revive_held = true
	for i in 60: ctrl._host_revive(0.05)
	if bool(ctrl.peers[2].down) or int(ctrl.peers[2].hp) != 50: fails.append("revive")
	if not ctrl.revive_seen: fails.append("revive_seen")
	# Separate money: guest buy deducts guest only
	ctrl._host_interact(2, "buy:smg")
	if int(ctrl.wallets[2]) >= 500: fails.append("guest wallet deduct")
	if int(ctrl.wallets[1]) != 500: fails.append("host wallet untouched")
	# Board repair pays guest $10 (damage a window first)
	for a in host.wave_actors: a.queue_free()
	host.wave_actors.clear(); host.wave_queue.clear()
	var w = host.d1_windows[0]
	w.boards = maxi(0, int(w.boards) - 1); w.coop_apply_boards(w.boards)
	ctrl.peers[2].pos = w.center_site + Vector3(0, 0, 0.5)
	var before_money := int(ctrl.wallets[2])
	ctrl._host_interact(2, "window:" + String(w.name))
	# repair() is async sequence; commit may land after frames
	await create_timer(1.6).timeout
	if int(ctrl.wallets[2]) != before_money + 10:
		fails.append("board pay guest %d -> %d" % [before_money, int(ctrl.wallets[2])])
	# Mystery host roll deducts guest, state rolling
	ctrl.peers[2].pos = Vector3(-2.40, 0, -7.2)
	before_money = int(ctrl.wallets[2])
	ctrl._host_interact(2, "mystery:d1")
	if int(ctrl.wallets[2]) != before_money - 30: fails.append("mystery deduct")
	if String(host.mystery_box.state) != "rolling": fails.append("mystery rolling")
	# Door: guest at gate, wallet deduct, open sync state
	var gate = host.get("service_gate")
	if is_instance_valid(gate):
		ctrl.peers[2].pos = Vector3(-7.4, 0, 90.25)
		before_money = int(ctrl.wallets[2])
		ctrl._host_interact(2, "door:north_service")
		if not bool(gate.purchased): fails.append("door open")
		if int(ctrl.wallets[2]) != before_money - 40: fails.append("door deduct")
	# Guest replica: fresh campaign as guest, apply snapshot dict manually
	set_meta("coop_campaign_role", "guest")
	set_meta("coop_campaign_peer", 2)
	var guest = packed.instantiate()
	root.add_child(guest)
	await process_frame
	await process_frame
	if not guest.coop_is_guest(): fails.append("guest role")
	if not guest.wave_actors.is_empty(): fails.append("guest must not self-spawn zombies %d" % guest.wave_actors.size())
	var gctrl = load("res://coop/campaign_coop.gd").new()
	root.add_child(gctrl)
	await process_frame
	gctrl.is_host = false; gctrl.my_peer = 2; gctrl.matched = true; gctrl.game = guest
	gctrl._ensure_peer(2, "operator_black")
	gctrl._apply_snapshot({"wave": 1, "players": [
		{"peer": 1, "pos": [0, 0, 16.1], "yaw": 0.0, "hp": 100, "down": false, "money": 500, "look": "operator_sand", "revive": 0.0, "seat": 0},
		{"peer": 2, "pos": [1.3, 0, 16.5], "yaw": 0.0, "hp": 80, "down": false, "money": 420, "look": "operator_black", "revive": 0.0, "seat": 1}],
		"zombies": [{"id": 77, "kind": "walker", "pos": [0, 0, 10], "yaw": 0.0, "hp": 3, "attack": -1.0, "recoil": 0.0}],
		"world": {"windows": [], "mystery": {}, "door_open": true}})
	if guest.wave_actors.size() != 1: fails.append("guest replica zombie %d" % guest.wave_actors.size())
	if guest.money != 420: fails.append("guest money mirror %d" % guest.money)
	if guest.health != 80: fails.append("guest hp mirror %d" % guest.health)
	var ggate = guest.get("service_gate")
	if is_instance_valid(ggate) and not bool(ggate.purchased): fails.append("guest door mirror")
	# Snapshot removal kills replica
	gctrl._apply_snapshot({"wave": 1, "players": [], "zombies": [], "world": {}})
	if not guest.wave_actors.is_empty(): fails.append("replica removal")
	if fails.is_empty():
		print("CAMPAIGN_COOP_SMOKE PASS")
		quit(0)
	else:
		print("CAMPAIGN_COOP_SMOKE FAIL ", fails)
		quit(1)
