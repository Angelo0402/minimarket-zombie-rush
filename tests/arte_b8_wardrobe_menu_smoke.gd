extends SceneTree
## Bloque8 Arte smoke: shared menu style is actually applied (title gold
## PLAY, glass buttons, pause card, wardrobe slot/swatch selection states,
## preview pedestal) and the real pause->wardrobe->back flow still works.
## Headless: godot --headless --path . --fixed-fps 60 \
##   --script res://tests/arte_b8_wardrobe_menu_smoke.gd
var checks: Dictionary = {}

func plate(b: BaseButton, state: String = "normal") -> StyleBoxFlat:
	return b.get_theme_stylebox(state) as StyleBoxFlat

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1170, 540)
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame
	checks.title_play_gold = plate(title.play).bg_color.is_equal_approx(Color("#ffcd72"))
	checks.title_play_ink_text = title.play.get_theme_color("font_color") \
		.is_equal_approx(Color("#1a1408"))
	checks.title_glass_buttons = plate(title.multiplayer_button).bg_color.a > 0.7 \
		and plate(title.settings_button).border_width_left == 7
	checks.title_focus_gold_edge = plate(title.play, "focus").border_color \
		.is_equal_approx(Color.WHITE)
	title.play.pressed.emit()
	var g: Node = null
	for i in range(600):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	checks.play_reaches_game = is_instance_valid(g)
	if not is_instance_valid(g):
		print("ARTE B8 SMOKE ", JSON.stringify(checks))
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	g.pause_panel.toggle_pause()
	await process_frame
	await process_frame
	var pp: Node = g.pause_panel
	checks.pause_card_glass = pp.scrim.visible and paused
	checks.pause_resume_gold = plate(pp.resume_button).bg_color \
		.is_equal_approx(Color("#ffcd72"))
	checks.pause_wardrobe_glass = plate(pp.wardrobe_button).border_width_left == 7
	pp.open_wardrobe()
	await process_frame
	await process_frame
	var w: Node = pp.wardrobe_panel
	checks.wardrobe_open = w.is_visible_in_tree() and paused
	checks.wardrobe_slot_selected_gold = plate(w.slot_buttons[0], "pressed") \
		.bg_color.is_equal_approx(Color("#ffcd72"))
	checks.wardrobe_buttons_glass = plate(w.back_button).border_width_left == 7 \
		and plate(w.auto_button).bg_color.a > 0.7
	var meshes := 0
	for c in w.preview_root.get_children():
		if c is MeshInstance3D:
			meshes += 1
	checks.preview_pedestal_and_ring = meshes >= 2 \
		and is_instance_valid(w.preview_actor) \
		and absf(w.preview_actor.position.y - 0.07) < 0.001
	# Pick a palette swatch: its ring must turn gold, others stay thin.
	w.select_slot(0)
	w.swatches[3].pressed.emit()
	await process_frame
	checks.swatch_selected_ring = plate(w.swatches[3]).border_width_left == 4 \
		and plate(w.swatches[3]).border_color.is_equal_approx(Color.WHITE) \
		and plate(w.swatches[0]).border_width_left == 2
	var turn_before: float = w.turn_y
	w.turn_button.pressed.emit()
	checks.turn_preview_rotates = not is_equal_approx(w.turn_y, turn_before) \
		and is_equal_approx(w.preview_actor.rotation.y, w.turn_y)
	w.back_button.pressed.emit()
	await process_frame
	checks.back_to_pause = paused and not w.visible and pp.pause_items.visible
	pp.toggle_pause()
	await process_frame
	checks.resume_unpauses = not paused and not pp.scrim.visible
	print("ARTE B8 SMOKE ", JSON.stringify(checks))
	var ok: bool = not checks.values().has(false)
	print("ARTE B8 SMOKE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
