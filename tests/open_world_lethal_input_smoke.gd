extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e, true)

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	check(g.scene_file_path == "res://open_world.tscn", "Title Play must open shared world")
	while g.intro_playing: await process_frame
	var full: int = g.grenades
	var before: int = g.fx.get_child_count()
	key(KEY_G)
	check(full == 2 and g.grenades == 1 and g.fx.get_child_count() == before + 1, "live G must consume one and spawn one effect")
	g.hurt_player(1000)
	check(g.health == 0 and not g.resetting_run, "exercise lethal input before reset")
	var ammo: int = g.ammo
	var remaining: int = g.grenades
	var effects: int = g.fx.get_child_count()
	key(KEY_G)
	check(g.grenades == remaining, "dead keyboard G consumed grenade")
	# Exercise the mobile grenade button's actual connected callback independently.
	g.throw_button.pressed.emit()
	check(g.grenades == remaining and g.fx.get_child_count() == effects, "dead grenade actions changed inventory or effects")
	g.fire()
	key(KEY_SHIFT)
	check(g.ammo == ammo and g.player_dash.active_left == 0.0, "dead fire/dash changed state")
	var old_id: int = g.get_instance_id()
	g.restart_run()
	await scene_changed
	g = current_scene
	while g.intro_playing: await process_frame
	check(g.get_instance_id() != old_id and g.health > 0 and g.grenades == full and not g.resetting_run, "restart must restore a fresh playable scene")
	g.throw_button.pressed.emit()
	check(g.grenades == full-1, "live HUD grenade must work after restart")
	print("LETHAL_INPUT failures=", failures)
	quit(0 if failures.is_empty() else 1)
