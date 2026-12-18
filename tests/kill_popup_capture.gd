extends SceneTree
## Kill popup feel capture (PRUEBA). Non-headless (Xvfb):
##   godot --path . --resolution 1170x540 --script res://tests/kill_popup_capture.gd -- /abs/out.png
## Asserts popups register, cap holds, alpha fades, kill=score (no $), cash=+$ on pickup only.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		print("KILL POPUP usage: -- <out.png>")
		quit(2)
		return
	var game: Node = (load("res://levels/night_district.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.intro_playing = false
	game.changing_map = false
	if game.banner:
		game.banner.hide()
	var hud: Control = game.combat_feedback_hud
	var base: Vector3 = game.player.global_position
	hud.show_kill_popup(base + Vector3(1.5, 0, -2.0), 100)
	hud.show_kill_popup(base + Vector3(-1.5, 0, -3.0), 250)
	hud.show_cash_popup(base + Vector3(0.0, 0, -4.0), 40)
	for i in 20:
		hud.show_kill_popup(base + Vector3(0, 0, -2), 100)
	var capped: bool = hud.popups.size() <= 14
	var fades: bool = hud.popup_alpha(0.0) == 1.0 and hud.popup_alpha(0.95) == 0.0
	var honest: bool = hud.popup_label("score", 100) == "+100" and hud.popup_label("cash", 10) == "+$10" and not hud.popup_label("score", 250).contains("$")
	hud.popups.clear()
	hud.show_kill_popup(base + Vector3(1.5, 0, -2.0), 100)
	hud.show_kill_popup(base + Vector3(-1.5, 0, -3.0), 500)
	hud.show_cash_popup(base + Vector3(0.0, 0, -4.0), 25)
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(args[0])
	print("KILL POPUP capped=", capped, " fades=", fades, " honest=", honest, " active=", hud.popups.size(), " labels=", hud.popups.map(func(p): return p["label"]))
	quit(0 if capped and fades and honest and hud.popups.size() == 3 else 1)
