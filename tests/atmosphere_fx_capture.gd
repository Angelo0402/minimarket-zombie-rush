extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fx := root.get_node("AtmosphereFx")
	fx.set_effect("sss", true)
	fx.set_effect("reflect", true)
	fx.set_effect("caustics", true)
	fx.set_effect("fog", true)
	fx.set_quality(1)
	var game = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(20):
		await process_frame
	game.set_process(false)
	preload("res://levels/riverfront_extension.gd").build(game)
	var fill := OmniLight3D.new()
	fill.name = "CaptureRiverFill"
	fill.light_energy = 2.4
	fill.omni_range = 28.0
	fill.light_color = Color(0.72, 0.86, 1.0)
	game.add_child(fill)
	fill.global_position = Vector3(-30.0, 4.2, 216.8)
	fx.set_effect("caustics", true)
	for i in range(8):
		await process_frame
	var cam := Camera3D.new()
	cam.fov = 58
	cam.current = true
	game.add_child(cam)
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var zombie_at := Vector3(0.2, 1.25, 16.1)
	var actors = game.get("wave_actors")
	if actors and actors.size() > 0 and is_instance_valid(actors[0]):
		zombie_at = (actors[0] as Node3D).global_position + Vector3(0, 1.25, 0)
	var shots := {
		"sss": [zombie_at + Vector3(1.15, 0.28, 1.55), zombie_at],
		"reflect": [Vector3(0.15, 1.05, 14.4), Vector3(0.0, 0.02, 10.4)],
		"caustics": [Vector3(-23.4, 2.6, 214.2), Vector3(-37.5, -0.25, 216.8)],
		"fog": [Vector3(0.35, 1.65, 10.2), Vector3(2.2, 2.4, 6.4)],
	}
	for effect in shots:
		fx.set_effect("sss", false)
		fx.set_effect("reflect", false)
		fx.set_effect("caustics", false)
		fx.set_effect("fog", false)
		fx.set_quality(1)
		await _shot(cam, shots[effect][0], shots[effect][1], "/opt/cursor/artifacts/fx_%s_before.png" % effect)
		fx.set_effect(effect, true)
		fx.set_quality(1)
		await _shot(cam, shots[effect][0], shots[effect][1], "/opt/cursor/artifacts/fx_%s_after.png" % effect)
		_report_delta(effect)
	print("ATMOSPHERE_FX_CAPTURE ", fx.status())
	quit(0)

func _shot(cam: Camera3D, from: Vector3, look: Vector3, path: String) -> void:
	cam.global_position = from
	cam.look_at(look, Vector3.UP)
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)
		print("saved ", path)

func _report_delta(effect: String) -> void:
	var before := Image.new()
	var after := Image.new()
	before.load("/opt/cursor/artifacts/fx_%s_before.png" % effect)
	after.load("/opt/cursor/artifacts/fx_%s_after.png" % effect)
	var changed := 0
	var total := 0
	var w := mini(before.get_width(), after.get_width())
	var h := mini(before.get_height(), after.get_height())
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			total += 1
			if before.get_pixel(x, y) != after.get_pixel(x, y):
				changed += 1
	print("DELTA ", effect, " ", changed, "/", total)
