extends SceneTree
## Block 1: touch stick moves, revive hold is networked, moving cancels it,
## shoulder fire prefers a zombie in front. No relay required.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var packed := load("res://coop/internet_coop.tscn") as PackedScene
	var arena := packed.instantiate()
	root.add_child(arena)
	await process_frame
	arena.matched = true
	arena.is_host = true
	arena.my_peer = 1
	arena.players[1].money = 500
	arena._spawn_player(2, "operator_black", Vector3(1.2, 0, 3.0))
	var start: Vector3 = arena.players[1].pos
	arena.stick = Vector2(0, -1)
	arena._move_local(0.4)
	var moved: bool = arena.players[1].pos.z < start.z - 0.5
	arena.stick = Vector2.ZERO
	# Guest downed two meters ahead. Host holds revive without walking.
	arena.players[2].pos = arena.players[1].pos + Vector3(0, 0, -1.2)
	arena.players[2].node.position = arena.players[2].pos
	arena.players[2].hp = 0
	arena.players[2].downed = true
	arena.revive_held = true
	var cancelled := false
	arena.stick = Vector2(1, 0)
	arena._publish_revive_hold()
	cancelled = not bool(arena.players[1].revive_held)
	arena.stick = Vector2.ZERO
	arena._publish_revive_hold()
	var held: bool = bool(arena.players[1].revive_held)
	arena._make_zombie(9, Vector3(40, 0, 40), 100)
	for i in 40:
		arena.zombies[9].pos = Vector3(40, 0, 40)
		arena._host_sim(0.06)
	var revived: bool = not bool(arena.players[2].downed) and int(arena.players[2].hp) == 50 and arena.revive_seen
	# Release must not finish a fresh down.
	arena.players[2].downed = true
	arena.players[2].hp = 0
	arena.players[2].revive = 0.0
	arena.revive_seen = false
	arena.revive_held = false
	arena._publish_revive_hold()
	for i in 40:
		if arena.zombies.has(9):
			arena.zombies[9].pos = Vector3(40, 0, 40)
		arena._host_sim(0.06)
	var no_auto: bool = bool(arena.players[2].downed) and not arena.revive_seen
	# Incoming guest hold message is what the host actually reads.
	arena.revive_seen = false
	arena.players[2].downed = true
	arena.players[2].hp = 0
	arena.players[2].revive = 0.0
	arena.players[1].revive_held = false
	arena._on_msg({"t": "revive_held", "from": 2, "held": true})
	# Peer 2 is down, so their own hold does not revive themselves. Host must hold.
	arena.players[2].revive_held = false
	arena.players[2].downed = false
	arena.players[2].hp = 100
	arena.players[1].downed = true
	arena.players[1].hp = 0
	arena.players[1].revive = 0.0
	arena.players[1].pos = arena.players[2].pos
	arena._on_msg({"t": "state", "from": 2, "pos": [arena.players[2].pos.x, 0, arena.players[2].pos.z], "revive_held": true, "hp": 100, "downed": false})
	for i in 40:
		if arena.zombies.has(9):
			arena.zombies[9].pos = Vector3(40, 0, 40)
		arena._host_sim(0.06)
	var net_revived: bool = not bool(arena.players[1].downed) and int(arena.players[1].hp) == 50
	# Aim cone: zombie ahead is chosen over a closer one behind.
	arena.zombies.clear()
	var face := -(arena.players[1].node as Node3D).global_transform.basis.z
	face.y = 0
	if face.length_squared() < 0.01:
		face = Vector3(0, 0, -1)
	face = face.normalized()
	arena._make_zombie(1, arena.players[1].pos - face * 1.5, 100)
	arena._make_zombie(2, arena.players[1].pos + face * 4.0, 100)
	var before: int = int(arena.aim_locks)
	arena._host_fire(1)
	var aimed_front: bool = int(arena.zombies[2].hp) < 100 and int(arena.zombies[1].hp) == 100
	var ok := moved and cancelled and held and revived and no_auto and net_revived and aimed_front
	print("BLOCK1 stick=", moved, " cancel=", cancelled, " held=", held, " revive=", revived, " no_auto=", no_auto, " net=", net_revived, " aim=", aimed_front, " locks=", arena.aim_locks - before, " pass=", ok)
	quit(0 if ok else 1)
