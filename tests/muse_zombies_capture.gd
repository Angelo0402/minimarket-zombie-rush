extends SceneTree
## Real gameplay capture: Muse's two original zombies walk at the player
## on the street, then Attack. PRUEBA proof for Angelo/Dot integration.
var g
var t := 0.0
var frame_no := 0
var out := ""
var zombies: Array = []
var players: Array = []
var attacked := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp/muse-zombies-frames"
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("launch")

func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for c in node.get_children():
		var hit := _find(c, type)
		if hit != null:
			return hit
	return null

func launch() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	g.player.position = Vector3(7.9, 0, 18.4)
	var spots := [Vector3(6.9, 0, 13.2), Vector3(9.0, 0, 13.8)]
	var paths := ["res://art/zombies/muse/cajero_nocturno.glb",
		"res://art/zombies/muse/repartidora_freezer.glb"]
	for i in 2:
		var z: Node3D = (load(paths[i]) as PackedScene).instantiate()
		z.position = spots[i]
		g.add_child(z)
		zombies.append(z)
		var ap := _find(z, "AnimationPlayer") as AnimationPlayer
		players.append(ap)
		if ap != null and ap.has_animation("Walk"):
			ap.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
			ap.play("Walk")
	process_frame.connect(run_frame)

func run_frame() -> void:
	t += 1.0 / 30.0
	for i in zombies.size():
		if not is_instance_valid(zombies[i]):
			continue
		var z: Node3D = zombies[i]
		var to_player: Vector3 = g.player.position - z.position
		to_player.y = 0
		if to_player.length() > 1.7:
			z.position += to_player.normalized() * (0.85 if i == 0 else 1.05) / 30.0
		z.look_at(Vector3(g.player.position.x, z.position.y, g.player.position.z), Vector3.UP)
	if t >= 2.6 and not attacked:
		attacked = true
		for ap in players:
			if ap != null and ap.has_animation("Attack"):
				ap.play("Attack")
	var mid: Vector3 = (zombies[0].position + zombies[1].position) * 0.5
	var d: Vector3 = mid - g.player.position
	g.yaw = atan2(-d.x, -d.z)
	g.pitch = 0.08
	g.move_camera()
	if frame_no % 2 == 0:
		root.get_texture().get_image().save_png("%s/%03d.png" % [out, frame_no / 2])
	frame_no += 1
	if t >= 4.2:
		print("MUSE_ZOMBIES CAPTURE frames=", frame_no / 2, " attacked=", attacked)
		quit(0 if attacked and frame_no / 2 >= 55 else 1)
