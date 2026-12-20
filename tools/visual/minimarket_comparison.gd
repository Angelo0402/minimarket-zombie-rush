extends SceneTree
## Developer-only opt-in. Launch with --script; never loaded by the shipped title.
const MARK := Vector3(2.90, 0, 5.96)
const ANCHORS := {
	"door_left": Vector3(1.40, 1.54, 9.03),
	"door_right": Vector3(-1.40, 1.54, 9.03),
	"window_left": Vector3(-2.94, 1.30, 9.03),
	"window_right": Vector3(-4.86, 1.30, 9.03),
	"cooler": Vector3(-5.01, 1.42, 5.76),
	"shelves": Vector3(4.62, 1.15, 4.8),
}

func _initialize() -> void:
	call_deferred("run")

func norm_project(camera: Camera3D, point: Vector3) -> Vector2:
	var rect := camera.get_viewport().get_visible_rect()
	return (camera.unproject_position(point) - rect.position) / rect.size

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	await process_frame
	if g.district != 1 or g.grenades != 2:
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1560, 720)
	while g.intro_playing:
		await process_frame
	var original_camera: Camera3D = g.camera
	var collision_before := var_to_bytes(g.map_boxes)
	var gate_before: bool = g.mercer_north_open()
	var env: Environment = original_camera.get_world_3d().environment
	var fog_before: float = env.fog_density
	g.player.position = MARK
	g.yaw = PI
	g.pitch = 0.0
	g.move_camera()
	await process_frame
	var camera: Camera3D = g.camera
	var screen := {}
	for name in ANCHORS:
		var p: Vector3 = ANCHORS[name]
		screen[name] = norm_project(camera, p)
		print(name, "=", screen[name], " behind=", camera.is_position_behind(p))
	var rig := g.player.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if not rig or rig.find_bone("Head") < 0 or not env:
		quit(1)
		return
	var head := norm_project(camera, rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin))
	var reticle: Vector2 = g.reticle.get_global_rect().get_center() / g.ui.get_global_rect().size
	var door: Vector2 = (screen.door_left + screen.door_right) * 0.5
	var window: Vector2 = (screen.window_left + screen.window_right) * 0.5
	var shot_ok: bool = camera == original_camera and camera.current and g.player.visible and absf(camera.fov - 69.0) < 0.01
	shot_ok = shot_ok and head.x > 0.16 and head.x < 0.40 and door.x > 0.48 and door.x < 0.65 and window.x > 0.70 and window.x < 0.86
	shot_ok = shot_ok and absf(reticle.x - 0.5) < 0.025 and absf(reticle.y - 0.5) < 0.025
	shot_ok = shot_ok and env.fog_enabled and is_equal_approx(env.fog_density, fog_before)
	print("head=", head, " door_center=", door, " window_center=", window, " reticle=", reticle, " camera=", camera.position, " viewport=", camera.get_viewport().get_visible_rect().size, " fog=", env.fog_density)
	# With --visual-interactive, leave the real game running at this checkpoint.
	if "--visual-interactive" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		return
	var player_before: Vector3 = g.player.position
	var camera_before := camera.position
	g.stick = Vector2(0, -0.65)
	await create_timer(0.28).timeout
	g.stick = Vector2.ZERO
	await process_frame
	var player_motion: float = g.player.position.distance_to(player_before)
	var camera_motion := camera.position.distance_to(camera_before)
	var gameplay_ok: bool = player_motion > 0.10 and camera_motion > 0.08 and g.mercer_north_open() == gate_before and var_to_bytes(g.map_boxes) == collision_before
	print("player_motion=", player_motion, " camera_motion=", camera_motion, " regression_ok=", gameplay_ok, " composition_geometry_ok=", shot_ok)
	quit(0 if shot_ok and gameplay_ok else 1)
