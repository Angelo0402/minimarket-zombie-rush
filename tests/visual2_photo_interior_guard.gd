extends SceneTree
## Visual2 photo QA guard (PRUEBA, Chief/QA/Opt seat).
## Reference photo: interior night minimarket, shoulder cam inside looking at
## the front door: chip shelves LEFT, drink coolers RIGHT, rain door CENTER,
## broken window RIGHT, red health bar + coin top-left, ROUND pill top-center,
## pistol ammo top-right, grenade 2 bottom-right.
## This loads the REAL partida scene (main.tscn, district 1 wave mode) - no
## fixture scene - and measures, in the live game:
##  1. interior composition (screen-space anchors from the shoulder camera)
##  2. camera never ends inside a wall/prop AABB (interior sweep, 8 yaws)
##  3. HUD/round state wired to the photo values (wave 2, coin 40, grenade 2)
##  4. interior routes walkable through constrain_move (door, aisles, window)
##  5. perf budget: node / mesh / light / unique-material counts (ceilings
##     set from the 74fadc6 baseline + headroom; raise only with a reason)
## Optional arg: PNG path - saves a real gameplay capture (needs a display,
## e.g. xvfb-run; headless still runs every measurement).
## Run: godot --headless --path . --fixed-fps 60 \
##        --script res://tests/visual2_photo_interior_guard.gd
var fails: Array[String] = []

# Perf ceilings, baseline measured on 74fadc6 (see printout), ~+12% headroom.
# Baseline 74fadc6 measured: nodes=1742 meshes=1235 lights=38
# unique_materials=371 map_boxes=355 (whole partida scene, 2 wave actors).
const MAX_NODES := 1950
const MAX_MESHES := 1380
const MAX_LIGHTS := 42
const MAX_MATERIALS := 415
const MAX_MAP_BOXES := 398
# Camera boom may compress against shelves/coolers (player auto-hides under
# SHOULDER_HIDE_NEAR=1.02); cap how many sweep poses collapse that far.
const MAX_COLLAPSED_POSES := 20 # measured 17/96 at 1560x720 on 74fadc6

func check(n: String, c: bool) -> void:
	print("V2QA ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	root.size = Vector2i(1560, 720)
	call_deferred("run")

func screen_norm(cam: Camera3D, world: Vector3) -> Vector2:
	var vp := root.get_visible_rect().size
	return cam.unproject_position(world) / vp

func walk(g: Node, from: Vector3, to: Vector3) -> Dictionary:
	var cur := from
	var steps := 0
	while steps < 600:
		var flat := Vector2(to.x - cur.x, to.z - cur.z)
		if flat.length() < 0.30:
			break
		var nxt: Vector3 = cur + Vector3(flat.normalized().x, 0, flat.normalized().y) * 0.08
		var moved: Vector3 = g.constrain_move(cur, nxt)
		if moved.distance_to(cur) < 0.001:
			break
		cur = moved
		steps += 1
	return {"end": cur, "dist": Vector2(to.x - cur.x, to.z - cur.z).length(), "steps": steps}

func run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	root.size = Vector2i(1560, 720)
	await process_frame
	var g: Node = current_scene
	for i in range(30):
		await process_frame
	g.set_process(false)
	g.health = 100
	g.money = 40
	g.wave = 2
	g.grenades = 2
	g.ammo = 4
	# Photo pose: inside the shop, shoulder cam facing the front door (+z).
	g.player.position = Vector3(0.8, 0, 1.0)
	g.yaw = PI
	g.pitch = -0.05
	g.camera_extension = -1.0
	g.move_camera()
	g.refresh()
	await process_frame
	await process_frame
	var cam: Camera3D = g.camera
	print("V2QA viewport=", root.get_visible_rect().size,
		" player=", g.player.position, " camera=", cam.position,
		" extension=", snappedf(g.camera_extension, 0.01),
		" wave_actors=", g.wave_actors.size())
	# --- 1. Interior composition vs photo anchors (normalized screen) ---
	var door := screen_norm(cam, Vector3(0, 1.6, 9.03))
	var shelf := screen_norm(cam, Vector3(4.91, 1.2, 4.8))
	var cooler := screen_norm(cam, Vector3(-5.20, 1.4, 5.2))
	var window_r := screen_norm(cam, Vector3(-3.9, 1.5, 9.03))
	var hero := screen_norm(cam, g.player.position + Vector3.UP * 1.30)
	var look: Node = g.get_node_or_null("StreetWetLook")
	var sign: Node3D = look.get_node_or_null("OpenNeon") if look else null
	var open_at := screen_norm(cam, sign.global_position) if sign else Vector2(-9, -9)
	print("V2QA anchors door=", door, " shelf=", shelf, " cooler=", cooler,
		" window=", window_r, " hero_head=", hero, " open_neon=", open_at)
	check("door_center_frame", door.x > 0.36 and door.x < 0.64 and door.y > 0.20 and door.y < 0.80)
	check("shelves_left_in_frame", shelf.x > -0.05 and shelf.x < 0.40 and shelf.y > 0.0 and shelf.y < 1.0)
	check("coolers_right_in_frame", cooler.x > 0.60 and cooler.x < 1.05 and cooler.y > 0.0 and cooler.y < 1.0)
	check("window_right_of_door", window_r.x > door.x + 0.08)
	check("hero_left_foreground", hero.x < 0.50 and hero.y > 0.35)
	check("open_neon_in_frame", sign != null and open_at.x > 0.0 and open_at.x < 1.0
		and open_at.y > 0.0 and open_at.y < 1.0)
	# Photo gap (printed, not asserted - arte seat owns the sign side):
	# photo OPEN sits LEFT of the door; report where it actually renders.
	print("V2QA photo_gap open_side=", "left" if open_at.x < door.x else "right",
		" (photo=left, readable; actual seen mirrored from inside)",
		" round_pill=digit_only (photo=ROUND 2 pill) banner='", g.banner.text,
		"' visible=", g.banner.visible, " ammo=", g.ammo, " (photo=4/inf)")
	# --- 2. Camera wall-clip sweep (interior spots x 8 yaws) ---
	var spots: Array[Vector3] = [
		Vector3(0, 0, 0), Vector3(0, 0, 7.5), Vector3(3.8, 0, 4.8),
		Vector3(-3.8, 0, 4.8), Vector3(3.8, 0, -6.5), Vector3(-3.8, 0, -6.5),
		Vector3(0, 0, -6.8), Vector3(1.5, 0, 8.2), Vector3(-1.5, 0, 8.2),
		Vector3(4.0, 0, 0), Vector3(-4.0, 0, 0), Vector3(0.8, 0, 1.0)]
	var clip_hits := 0
	var min_ext := 99.0
	var collapsed := 0
	var worst := ""
	var worst_ext := ""
	for spot in spots:
		for k in range(8):
			g.player.position = spot
			g.yaw = float(k) * PI / 4.0
			g.pitch = 0.0
			g.camera_extension = -1.0
			g.move_camera()
			if g.camera_extension < min_ext:
				min_ext = g.camera_extension
				worst_ext = "spot=%s yaw=%.2f" % [spot, g.yaw]
			if g.camera_extension < 1.02:
				collapsed += 1
			for body: AABB in g.map_boxes:
				if body.end.y <= 0.05 or body.position.y >= 3.70:
					continue # floor tiles / ceiling slab, camera never there
				if body.grow(0.01).has_point(cam.position):
					clip_hits += 1
					worst = "spot=%s yaw=%.2f cam=%s box=%s" % [spot, g.yaw, cam.position, body]
					break
	print("V2QA camera_sweep poses=", spots.size() * 8, " clip_hits=", clip_hits,
		" min_extension=", snappedf(min_ext, 0.01), " at ", worst_ext,
		" collapsed_poses(<1.02)=", collapsed, " ", worst)
	check("camera_no_wall_clip", clip_hits == 0)
	check("camera_collapsed_capped", collapsed <= MAX_COLLAPSED_POSES)
	# --- 3. HUD / round wiring at photo values ---
	g.player.position = Vector3(0.8, 0, 1.0)
	g.yaw = PI
	g.pitch = -0.05
	g.camera_extension = -1.0
	g.move_camera()
	g.refresh()
	var hud: Control = g.mobile_combat_hud
	var regions: Array = hud.regions()
	var vp := root.get_visible_rect()
	var regions_ok: bool = regions.size() == 3
	for r: Rect2 in regions:
		regions_ok = regions_ok and vp.encloses(r)
	regions_ok = regions_ok and regions[0].end.x < regions[1].position.x \
		and regions[1].end.x < regions[2].position.x
	print("V2QA hud wave=", hud.wave, " coins=", hud.coins, " hp=", hud.hit_points,
		" weapon=", hud.weapon, " rounds=", hud.rounds,
		" grenade_btn=", g.throw_button.text, " regions=", regions)
	check("hud_round_2", hud.wave == 2)
	check("hud_coin_40_hp_100", hud.coins == 40 and hud.hit_points == 100)
	check("hud_pistol_4", hud.weapon == "PISTOL" and hud.rounds == 4)
	check("hud_grenade_2", g.throw_button.text == "GRENADE  2" and not g.throw_button.disabled)
	check("hud_regions_ordered_inside", regions_ok)
	# --- 4. Interior routes (real constrain_move walking) ---
	var routes := {
		"center_to_door_inside": [Vector3(0, 0, 0), Vector3(0, 0, 8.5)],
		"door_to_street": [Vector3(0, 0, 8.5), Vector3(0, 0, 11.5)],
		"center_to_shelf_aisle": [Vector3(0, 0, 0), Vector3(3.9, 0, 4.8)],
		"center_to_cooler_aisle": [Vector3(0, 0, 0), Vector3(-3.9, 0, 4.8)],
		"center_to_back": [Vector3(0, 0, 0), Vector3(0, 0, -6.8)],
		"center_to_window_inside": [Vector3(0, 0, 4), Vector3(-3.9, 0, 8.2)],
	}
	for name: String in routes:
		var r: Dictionary = walk(g, routes[name][0], routes[name][1])
		print("V2QA route ", name, " end=", r.end, " dist=", snappedf(r.dist, 0.01),
			" steps=", r.steps)
		check("route_" + name, r.dist < 0.35)
	# --- 5. Perf budget counts (whole live partida scene) ---
	var nodes := 0
	var meshes := 0
	var lights := 0
	var multimeshes := 0
	var materials := {}
	var stack: Array[Node] = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nodes += 1
		if n is MeshInstance3D:
			meshes += 1
			var mi := n as MeshInstance3D
			if mi.material_override:
				materials[mi.material_override.get_instance_id()] = true
			if mi.mesh:
				for s in range(mi.mesh.get_surface_count()):
					var m: Material = mi.get_surface_override_material(s)
					if m == null:
						m = mi.mesh.surface_get_material(s)
					if m:
						materials[m.get_instance_id()] = true
		elif n is MultiMeshInstance3D:
			multimeshes += 1
		if n is Light3D:
			lights += 1
		for c in n.get_children():
			stack.append(c)
	print("V2QA perf nodes=", nodes, " meshes=", meshes, " lights=", lights,
		" multimeshes=", multimeshes, " unique_materials=", materials.size(),
		" map_boxes=", g.map_boxes.size())
	check("perf_nodes", nodes <= MAX_NODES)
	check("perf_meshes", meshes <= MAX_MESHES)
	check("perf_lights", lights <= MAX_LIGHTS)
	check("perf_materials", materials.size() <= MAX_MATERIALS)
	check("perf_map_boxes", g.map_boxes.size() <= MAX_MAP_BOXES)
	# --- Optional real gameplay capture ---
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1 and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_png(args[0])
		print("V2QA capture=", args[0], " err=", err)
		check("capture_saved", err == OK)
	print("V2QA ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
