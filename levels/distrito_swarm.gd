extends Node3D
## Extra street packs around Distrito v3. Round zombies stay on wave_actors.
## Uses the open-world walker/muse GLB skins. LOD: full, reduced tick, impostor, despawn.

const CLOSE := 22.0
const MID := 55.0
const FAR := 140.0
var game: Node
var density := 1.0
var actors: Array[Node3D] = []
var packs: Array[Dictionary] = []
var crowd: MultiMeshInstance3D
var crowd_mesh: MultiMesh
var noise_at := Vector3.INF
var noise_left := 0.0
var tick_i := 0
var rng := RandomNumberGenerator.new()

func configure(g: Node) -> void:
	game = g
	name = "DistritoSwarm"
	rng.seed = 90421
	density = _density()
	_crowd()
	_seed()
	set_process(true)

func hear_noise(at: Vector3) -> void:
	noise_at = at
	noise_left = 4.5

func shootable() -> Array[Node3D]:
	var live: Array[Node3D] = []
	for actor in actors:
		if is_instance_valid(actor) and actor.visible and int(actor.get_meta("hp", 0)) > 0:
			live.append(actor)
	return live

func owns(actor: Node3D) -> bool:
	return actors.has(actor)

func counts() -> Dictionary:
	var close := 0
	var mid := 0
	var far := 0
	for actor in actors:
		if not is_instance_valid(actor):
			continue
		match String(actor.get_meta("swarm_lod", "")):
			"close":
				close += 1
			"mid":
				mid += 1
			"far":
				far += 1
	return {"close": close, "mid": mid, "far": far, "rigs": actors.size(), "impostors": crowd_mesh.instance_count if crowd_mesh else 0, "density": density, "packs": packs.size()}

func hit(actor: Node3D, where: Vector3, damage: int) -> void:
	if not owns(actor):
		return
	var hp := int(actor.get_meta("hp")) - damage
	game.blood_hit(actor, where, hp <= 0)
	actor.set_meta("hp", hp)
	hear_noise(actor.position)
	if hp > 0:
		return
	actors.erase(actor)
	game.money += 10
	actor.queue_free()

func _process(dt: float) -> void:
	if game == null or game.player == null or game.get_tree().paused:
		return
	tick_i += 1
	noise_left = maxf(0.0, noise_left - dt)
	_stream()
	_packs(dt)
	_actors(dt)
	_impostors()

func _density() -> float:
	var file := ConfigFile.new()
	if file.load("user://settings.cfg") == OK:
		var value: Variant = file.get_value("controls", "horde_density", 1.0)
		if value is float or value is int:
			return clampf(float(value), 0.5, 1.8)
	return 1.0

func _caps() -> Dictionary:
	return {"close": int(round(14.0 * density)), "mid": int(round(22.0 * density)), "impostors": int(round(80.0 * density))}

func _seed() -> void:
	packs.clear()
	var spots: Array[Vector3] = []
	var expand: Node = game.get_node_or_null("DistritoExpandPRUEBA")
	if expand and expand.has_meta("street_spots"):
		spots.assign(expand.get_meta("street_spots"))
	spots.append(Vector3(-28, 0, 55))
	spots.append(Vector3(28, 0, 55))
	spots.append(Vector3(0, 0, 78))
	spots.append(Vector3(-36, 0, 40))
	var want := mini(int(round(8.0 * density)), spots.size())
	for i in range(want):
		packs.append({"center": spots[i], "goal": spots[(i + 1) % spots.size()], "mode": "wander", "size": 4 + i % 4})

func _stream() -> void:
	var player: Vector3 = game.player.position
	var caps := _caps()
	var close_n := 0
	var mid_n := 0
	for actor in actors:
		if is_instance_valid(actor) and actor.position.distance_to(player) < CLOSE:
			close_n += 1
		elif is_instance_valid(actor) and actor.position.distance_to(player) < MID:
			mid_n += 1
	for pack in packs:
		var center: Vector3 = pack.center
		if center.distance_to(player) > 96.0:
			continue
		var members := 0
		for actor in actors:
			if is_instance_valid(actor) and actor.position.distance_to(center) < 8.0:
				members += 1
		var need: int = int(pack.size) - members
		while need > 0:
			var site := center + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
			site = game.constrain_move(site, site)
			var dist := site.distance_to(player)
			if dist < 7.0 or dist >= MID:
				break
			if dist < CLOSE and close_n >= int(caps.close):
				break
			if dist >= CLOSE and mid_n >= int(caps.mid):
				break
			_spawn(site)
			if dist < CLOSE:
				close_n += 1
			else:
				mid_n += 1
			need -= 1

func _spawn(site: Vector3) -> void:
	var actor := Node3D.new()
	game.add_child(actor)
	actor.position = site
	var roll := rng.randf()
	var kind := "brute" if roll > 0.92 else "runner" if roll > 0.7 else "walker"
	actor.scale = Vector3.ONE * (1.54 if kind == "brute" else 0.91 if kind == "runner" else 1.0)
	actor.set_meta("kind", kind)
	actor.set_meta("hp", 8 if kind == "brute" else 2 if kind == "runner" else 3)
	actor.set_meta("speed", 0.87 if kind == "brute" else 2.52 if kind == "runner" else 1.24)
	actor.set_meta("attack", -1.0)
	actor.set_meta("anim_clock", rng.randf() * 3.0)
	actor.set_meta("alarm_slot", actors.size())
	actor.set_meta("swarm", true)
	actor.set_meta("swarm_lod", "close")
	game.character(actor, true, kind)
	preload("res://levels/open_world_walker_skin.gd").equip(actor, true)
	actors.append(actor)

func _packs(dt: float) -> void:
	var player: Vector3 = game.player.position
	for pack in packs:
		var center: Vector3 = pack.center
		if noise_left > 0.0 and center.distance_to(noise_at) < 42.0:
			pack.mode = "noise"
			pack.goal = noise_at
		elif center.distance_to(player) < 28.0:
			pack.mode = "hunt"
			pack.goal = player
		else:
			pack.mode = "wander"
			if center.distance_to(pack.goal) < 2.5:
				pack.goal = center + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))
		var step: Vector3 = pack.goal - center
		step.y = 0.0
		if step.length() > 0.05:
			center += step.normalized() * (3.2 if pack.mode != "wander" else 1.5) * dt
			center = game.constrain_move(center, center)
		pack.center = center

func _actors(dt: float) -> void:
	var player: Vector3 = game.player.position
	var i := actors.size() - 1
	while i >= 0:
		var actor: Node3D = actors[i]
		if not is_instance_valid(actor):
			actors.remove_at(i)
			i -= 1
			continue
		var dist := actor.position.distance_to(player)
		if dist > FAR:
			actor.queue_free()
			actors.remove_at(i)
			i -= 1
			continue
		if dist > MID:
			actor.visible = false
			actor.set_meta("swarm_lod", "far")
			i -= 1
			continue
		var lod := "close" if dist < CLOSE else "mid"
		actor.visible = true
		actor.set_meta("swarm_lod", lod)
		if lod == "mid" and tick_i % 3 != 0:
			i -= 1
			continue
		_steer(actor, dt * (3.0 if lod == "mid" else 1.0), lod == "close")
		i -= 1

func _steer(actor: Node3D, dt: float, full: bool) -> void:
	var kind: String = actor.get_meta("kind")
	var to_player: Vector3 = game.player.position - actor.position
	var reach := 1.4 if kind == "brute" else 1.02 if kind == "runner" else 0.92
	var goal: Vector3 = game.player.position if to_player.length() < 30.0 or noise_left > 0.0 else _pack_goal(actor)
	if noise_left > 0.0 and actor.position.distance_to(noise_at) < 42.0:
		goal = noise_at
	if to_player.length() <= reach:
		game.hurt_player(12 if kind != "brute" else 23, actor.global_position)
		return
	var heading: Vector3 = goal - actor.position
	heading.y = 0.0
	if heading.length() < 0.08:
		return
	heading = heading.normalized()
	if full:
		heading = _separate(actor, heading)
	var speed := float(actor.get_meta("speed"))
	actor.position = game.constrain_move(actor.position, actor.position + heading * speed * dt)
	actor.rotation.y = atan2(heading.x, heading.z)
	if actor.has_meta(&"walker_visual"):
		preload("res://levels/open_world_walker_motion.gd").tick(actor, dt)
	else:
		preload("res://zombie_motion.gd").animate(actor, kind, 1.0, -1.0, 0.0, dt)

func _pack_goal(actor: Node3D) -> Vector3:
	var best: Vector3 = actor.position
	var best_d := INF
	for pack in packs:
		var d: float = actor.position.distance_to(pack.center)
		if d < best_d:
			best_d = d
			best = pack.center
	return best

func _separate(actor: Node3D, heading: Vector3) -> Vector3:
	var push := Vector3.ZERO
	for other in actors:
		if other == actor or not is_instance_valid(other) or not other.visible:
			continue
		var gap := actor.position - other.position
		var distance := gap.length()
		if distance > 0.01 and distance < 1.0:
			push += gap.normalized() * (1.0 - distance) * 0.6
	return (heading + push).limit_length()

func _crowd() -> void:
	crowd = MultiMeshInstance3D.new()
	crowd.name = "SwarmImpostors"
	crowd_mesh = MultiMesh.new()
	crowd_mesh.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.28
	mesh.height = 1.55
	crowd_mesh.mesh = mesh
	crowd.multimesh = crowd_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6f8a45")
	crowd.material_override = mat
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowd)

func _impostors() -> void:
	var caps := _caps()
	var player: Vector3 = game.player.position
	var points: Array[Vector3] = []
	for actor in actors:
		if is_instance_valid(actor) and String(actor.get_meta("swarm_lod", "")) == "far":
			points.append(actor.position)
	for pack in packs:
		var center: Vector3 = pack.center
		var dist := center.distance_to(player)
		if dist < CLOSE or dist > FAR:
			continue
		for n in range(int(pack.size)):
			if points.size() >= int(caps.impostors):
				break
			points.append(center + Vector3(sin(float(n) * 1.7 + game.tick) * 1.6, 0, cos(float(n) * 1.3) * 1.6))
	crowd_mesh.instance_count = points.size()
	for i in range(points.size()):
		var p: Vector3 = points[i]
		crowd_mesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, 0.78, p.z)))
