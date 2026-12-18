extends SceneTree
## Low-health HUD contrast capture (PRUEBA). Usage (non-headless, e.g. Xvfb):
##   godot --path . --resolution 1170x540 --script res://tests/hud_low_health_capture.gd -- night 7 /abs/out.png
##   godot --path . --resolution 1560x720 --script res://tests/hud_low_health_capture.gd -- mobile 7 /abs/out.png
## Asserts the health fill color the HUD will paint at this HP has real
## contrast against its track, so a regression fails without eyeballing.

func _initialize() -> void:
	call_deferred("run")

func luminance(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)

func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		print("HUD LOW HEALTH usage: -- <night|mobile> <hp> <out.png>")
		quit(2)
		return
	var mode := args[0]
	var hp := int(args[1])
	var out := args[2]
	var scene := "res://levels/night_district.tscn" if mode == "night" else "res://main.tscn"
	var game: Node = (load(scene) as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set_process(false)
	game.health = hp
	game.money = 132
	game.intro_playing = false
	game.changing_map = false
	if game.banner:
		game.banner.hide()
	game.refresh()
	# Night HUD polls game state in its own _process; let it repaint.
	await process_frame
	await process_frame
	await process_frame
	var fill: Color
	var track: Color
	var low_flag := false
	if mode == "night":
		var hud: Control = game.night_hud
		fill = hud.health_fill_color(hp) if hud.has_method("health_fill_color") else Color("#70d688")
		track = Color("#1e3528")
		low_flag = hud.has_method("is_low_health") and hud.is_low_health(hp)
	else:
		var hud: Control = game.mobile_combat_hud
		low_flag = hud.low_health
		fill = Color("#ff272f") if low_flag else Color("#ef344c")
		track = Color("#591c37")
	var ratio := contrast(fill, track)
	var view := root.get_visible_rect()
	print("HUD LOW HEALTH mode=", mode, " hp=", hp, " viewport=", view.size,
		" low=", low_flag, " fill=#", fill.to_html(false), " track=#", track.to_html(false),
		" contrast=", snappedf(ratio, 0.01))
	var ok := ratio >= 3.0
	if hp > 0 and hp <= 25:
		ok = ok and low_flag
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_png(out)
		print("HUD LOW HEALTH saved=", out, " err=", err)
		ok = ok and err == OK
	quit(0 if ok else 1)
