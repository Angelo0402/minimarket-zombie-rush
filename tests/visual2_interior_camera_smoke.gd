extends SceneTree
## Visual2 PRUEBA (photo framing): district 1 starts INSIDE the minimarket
## on the real lobby->match route (main.tscn), low shoulder, hero left of
## center, doorway/windows/zombie entries ahead, aim through the doorway.
## No fixture teleport: framing is asserted at the actual spawn, movement
## uses the real _process/stick + skeleton, exit uses constrain_move steps.
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("VISUAL2 ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(1560, 720)
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.set_process(false)
	g.move_camera()
	var rect := root.get_visible_rect()
	print("VISUAL2 rect=", rect.size, " player=", g.player.position, " yaw=", g.yaw,
		" cam=", g.camera.position, " ext=", g.camera_extension)
	var p: Vector3 = g.player.position
	# Spawn: interior aisle, clear of every collision volume at waist height.
	check("spawn_interior", p.z < g.DOOR_Z - 2.0 and p.z > -2.0 and absf(p.x) < 4.25)
	var clear := true
	for body: AABB in g.map_boxes:
		if body.grow(0.27).has_point(p + Vector3.UP * 0.73):
			clear = false
	check("spawn_collision_clear", clear)
	# Facing the doorway (+z), not the back wall.
	var fwd: Vector3 = Basis(Vector3.UP, g.yaw) * Vector3.FORWARD
	check("facing_doorway", fwd.z > 0.9)
	# Low shoulder: camera near hero head height (crown ~1.38), unobstructed.
	check("camera_low_unobstructed", g.camera.position.y > 1.40 and g.camera.position.y < 1.78
		and g.camera_extension > 3.4 and g.player.visible)
	check("perspective_reticle", g.camera.projection == Camera3D.PROJECTION_PERSPECTIVE and g.reticle.visible)
	# Hero left, not giant, center free (normalized screen space).
	var hero_c: Vector2 = g.camera.unproject_position(p + Vector3.UP * 0.9) / rect.size
	var crown: Vector2 = g.camera.unproject_position(p + Vector3.UP * 1.38) / rect.size
	var shoes: Vector2 = g.camera.unproject_position(p) / rect.size
	print("VISUAL2 hero_c=", hero_c, " crown=", crown, " shoes=", shoes)
	check("hero_left", hero_c.x > 0.14 and hero_c.x < 0.36)
	check("hero_not_giant", crown.y > 0.36 and crown.y < 0.60 and shoes.y > 0.66 and shoes.y < 0.90
		and shoes.y - crown.y > 0.20 and shoes.y - crown.y < 0.44)
	# Doorway near center, right window visible, an entering zombie in frame.
	var door: Vector2 = g.camera.unproject_position(Vector3(0, 1.55, g.DOOR_Z)) / rect.size
	var win_r: Vector2 = g.camera.unproject_position(Vector3(-3.9, 1.48, g.DOOR_Z)) / rect.size
	print("VISUAL2 door=", door, " win_r=", win_r)
	check("doorway_center", door.x > 0.40 and door.x < 0.60 and door.y > 0.28 and door.y < 0.58)
	check("window_right_visible", win_r.x > 0.60 and win_r.x < 0.95 and win_r.y > 0.28 and win_r.y < 0.60)
	var zombie_in_frame := false
	for a in g.wave_actors:
		if a.has_meta("entering_through") and not g.camera.is_position_behind(a.position + Vector3.UP):
			var sp: Vector2 = g.camera.unproject_position(a.position + Vector3.UP) / rect.size
			print("VISUAL2 actor=", a.position, " screen=", sp)
			if sp.x > 0.0 and sp.x < 1.0 and sp.y > 0.0 and sp.y < 1.0:
				zombie_in_frame = true
	check("zombie_entry_in_frame", zombie_in_frame)
	# Aim center: the reticle ray crosses the doorway opening, not the pier.
	var eye: Vector3 = g.camera.project_ray_origin(rect.size * 0.5)
	var sight: Vector3 = g.camera.project_ray_normal(rect.size * 0.5)
	var t: float = (g.DOOR_Z - eye.z) / sight.z if absf(sight.z) > 0.001 else -1.0
	var cross: Vector3 = eye + sight * t
	print("VISUAL2 aim_cross_door=", cross)
	check("aim_through_doorway", t > 0.0 and absf(cross.x) < g.DOOR_HALF_WIDTH and cross.y > 0.4 and cross.y < 2.7)
	# Lobby look / skeleton preserved in match.
	check("avatar_small_skeleton15", is_equal_approx(g.player.scale.x, 0.78)
		and g.player.get_node("CharacterSkeleton").get_bone_count() == 15)
	# Real movement: stick forward through _process moves the hero toward the
	# door and animates leg/shin joints (full skeleton locomotion).
	var leg0: float = g.player.get_node("LegL").rotation.x
	var shin0: float = g.player.get_node("LegL/ShinL").rotation.x
	var start: Vector3 = g.player.position
	g.stick = Vector2(0, -1)
	var leg_span := 0.0
	for i in range(36):
		g._process(1.0 / 60.0)
		leg_span = maxf(leg_span, absf(g.player.get_node("LegL").rotation.x - leg0))
	g.stick = Vector2.ZERO
	print("VISUAL2 moved=", start, "->", g.player.position, " leg_span=", leg_span,
		" shin=", shin0, "->", g.player.get_node("LegL/ShinL").rotation.x)
	check("real_movement_toward_door", g.player.position.z > start.z + 0.5 and g.player.position.z < g.DOOR_Z)
	check("skeleton_legs_animate", leg_span > 0.05)
	# Real route out: collision-checked steps through the doorway to street,
	# and the solid pier still blocks a straight wall crossing.
	var pos: Vector3 = g.player.position
	for goal in [Vector3(0, 0, 7.6), Vector3(0, 0, 8.6), Vector3(0, 0, 10.7)]:
		for i in range(240):
			var d: Vector3 = goal - pos
			d.y = 0.0
			if d.length() < 0.08:
				break
			pos = g.constrain_move(pos, pos + d.normalized() * 0.05)
	print("VISUAL2 exit_route_end=", pos)
	check("exit_route_real", pos.z > g.DOOR_Z + 1.0 and absf(pos.x) < 1.16)
	check("wall_still_blocks", g.constrain_move(Vector3(3, 0, 10), Vector3(3, 0, 8)).z > g.DOOR_Z)
	print("VISUAL2 RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
