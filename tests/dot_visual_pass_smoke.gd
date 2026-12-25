extends SceneTree
## Native runtime checks, not pixel, GPU timing, or Galaxy performance evidence.
## Run with a clean user:// and --headless --fixed-fps 60.
const Settings := preload("res://menu/control_settings.gd")
const PROFILE_NODE := ^"DotVisualPass"
const OUTLINE_PATH := "res://levels/open_world_zombie_outline.gdshader"
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	var title = current_scene
	title.settings_button.pressed.emit()
	var title_settings = title.settings
	title_settings.tabs.current_tab = 2
	await process_frame
	check(title_settings.visual_profile.is_visible_in_tree(), "quality selector on Graphics")
	check(Settings.read_visual_profile(ConfigFile.new()) == "balanced", "new config defaults to balanced")
	var old_scale := root.scaling_3d_scale
	title_settings.visual_profile.select(2)
	title_settings.visual_profile.item_selected.emit(2)
	check(Settings.read_visual_profile(Settings.read()) == "quality" and is_equal_approx(old_scale, root.scaling_3d_scale), "title persists quality without changing resolution")
	title_settings.back_button.pressed.emit()
	title.play.pressed.emit()
	await scene_changed
	var game = current_scene
	var frames := 0
	while game.intro_playing and frames < 900:
		await process_frame
		frames += 1
	await process_frame
	check(not game.intro_playing and game.is_open_world_run(), "real title -> campaign")
	game.set_process(false)
	var pass_node = game.get_node_or_null(PROFILE_NODE)
	if pass_node == null:
		check(false, "missing campaign visual pass")
		finish()
		return
	var env: Environment = game.get_world_3d().environment
	var actors: Array = game.wave_actors.duplicate()
	var roster := []
	for actor in actors:
		roster.append([actor, actor.get_meta(&"hp", 0), actor.transform])
	var player: Node3D = game.player
	var hud: Control = game.night_hud
	var initial := [game.money, game.health, game.wave, player.transform, hud]
	var ambient := [env.sky, env.background_mode, env.fog_enabled, env.fog_density, env.ambient_light_color, env.tonemap_exposure]
	check(pass_node.profile == "quality", "campaign consumed title quality")
	game.pause_panel.toggle_pause()
	game.pause_panel.open_settings()
	await process_frame
	var settings = game.pause_panel.settings_panel
	settings.tabs.current_tab = 2
	check(settings.visual_profile.selected == 2, "pause restores title quality")
	settings.visual_profile.select(1)
	settings.visual_profile.item_selected.emit(1)
	check(pass_node.profile == "balanced" and Settings.read_visual_profile(Settings.read()) == "balanced" and root.scaling_3d_scale == old_scale, "paused UI applies balanced without changing 3D resolution")
	settings.back_button.pressed.emit()
	game.pause_panel.toggle_pause()
	var moon: DirectionalLight3D = game.get_node_or_null(^"DotSoftMoonShadows") as DirectionalLight3D
	check(moon != null, "moon installed on real level")
	# Keep the original GPU-facing material overrides. No fake test actor.
	pass_node.apply_profile("performance")
	var samples := []
	for actor in actors:
		if not actor.has_meta(&"walker_mesh"): continue
		var mesh := actor.get_meta(&"walker_mesh") as MeshInstance3D
		if not mesh or not mesh.mesh: continue
		for index in mesh.mesh.get_surface_count():
			var base := mesh.get_surface_override_material(index) as StandardMaterial3D
			if not base or base.rim_enabled or base.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL: continue
			var outline := base.next_pass as ShaderMaterial
			if not outline or not outline.shader or outline.shader.resource_path != OUTLINE_PATH: continue
			var width := float(outline.get_shader_parameter("outline_width"))
			check(width > 0 and width <= 0.006 and "depth_test_disabled" not in outline.shader.code, "original outline remains thin and occluded")
			samples.append([mesh, index, base, outline, mesh.mesh.surface_get_material(index)])
	check(not samples.is_empty(), "live ordinary walkers have outline materials to exercise")
	for mode: String in ["balanced", "quality", "performance", "balanced"]:
		pass_node.apply_profile(mode)
		pass_node.refresh_actors()
		var active := mode != "performance"
		check(pass_node.profile == mode, "profile selected: " + mode)
		check(env.tonemap_mode == Environment.TONE_MAPPER_ACES, "ACES: " + mode)
		check(env.glow_enabled == active, "bloom state: " + mode)
		if active:
			check(env.glow_hdr_threshold > 1.0 and env.glow_intensity > 0 and env.glow_intensity < 0.5 and env.glow_hdr_luminance_cap <= 8.0, "bounded HDR bloom: " + mode)
		check(game.find_children("DotSoftMoonShadows", "DirectionalLight3D", true, false).size() == 1, "one Dot moon across switches")
		if moon:
			check(moon == game.get_node(^"DotSoftMoonShadows") and moon.shadow_enabled == active and moon.visible == active, "moon state: " + mode)
			if active:
				check(moon.directional_shadow_max_distance > 0 and moon.directional_shadow_max_distance <= 32 and moon.light_energy < 0.5, "bounded shadows: " + mode)
		for sample in samples:
			var mesh: MeshInstance3D = sample[0]
			var mat := mesh.get_active_material(sample[1]) as StandardMaterial3D
			var base: StandardMaterial3D = sample[2]
			check(mat != null and mat.next_pass == sample[3] and base.next_pass == sample[3] and mesh.mesh.surface_get_material(sample[1]) == sample[4], "preserve outline and source: " + mode)
			if not mat: continue
			check(mat.rim_enabled == active and not base.rim_enabled, "native rim state: " + mode)
			if active:
				check(mat != base and mat.rim > 0 and mat.rim < 0.2 and mat.albedo_color == base.albedo_color and mat.albedo_texture == base.albedo_texture and mat.normal_texture == base.normal_texture and mat.transparency == base.transparency and mat.emission_enabled == base.emission_enabled, "rim-only treatment: " + mode)
			else:
				check(mat == base, "restore exact original override")
		check(game.get_world_3d().environment == env and ambient == [env.sky, env.background_mode, env.fog_enabled, env.fog_density, env.ambient_light_color, env.tonemap_exposure], "preserve authored environment")
		check(game.player == player and initial == [game.money, game.health, game.wave, player.transform, game.night_hud], "preserve player, HUD and campaign counters")
		check(game.wave_actors == actors, "preserve actor roster")
		for row in roster:
			check(row[0].get_meta(&"hp", 0) == row[1] and row[0].transform == row[2], "preserve health and transform")
	print("source surfaces=", samples.size(), " actors=", actors.size())
	finish()

func finish() -> void:
	print("DOT_VISUAL_PASS_SMOKE ", "PASS" if failures.is_empty() else "FAIL", " ", failures)
	quit(0 if failures.is_empty() else 1)
