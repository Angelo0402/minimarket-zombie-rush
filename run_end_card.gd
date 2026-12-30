extends CanvasLayer
## PRUEBA skills 2026-12-30: engagement 02/05/13/18 + quality gate.
## Solo death recap: round, kills, personal best, Retry/Menu equal.
## Flag in user://records.cfg [endcard] enabled=false restores auto-restart.
signal retry_requested
signal menu_requested
const PATH := "user://records.cfg"
var card: PanelContainer
var title_label: Label
var stats_label: Label
var retry_button: Button
var menu_button: Button
var shown := false

static func enabled() -> bool:
	var f := ConfigFile.new()
	if f.load(PATH) != OK: return true
	return bool(f.get_value("endcard", "enabled", true))

static func record_run(wave: int, kills: int) -> Dictionary:
	var f := ConfigFile.new()
	f.load(PATH)
	var best_wave := int(f.get_value("records", "best_wave", 0))
	var best_kills := int(f.get_value("records", "best_kills", 0))
	var new_best := wave > best_wave
	best_wave = maxi(best_wave, wave)
	best_kills = maxi(best_kills, kills)
	f.set_value("records", "best_wave", best_wave)
	f.set_value("records", "best_kills", best_kills)
	f.save(PATH)
	return {"best_wave": best_wave, "best_kills": best_kills, "new_best": new_best}

func _ready() -> void:
	layer = 20
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	card = PanelContainer.new()
	card.custom_minimum_size = Vector2(420, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 28)
	box.add_child(title_label)
	stats_label = Label.new()
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 22)
	box.add_child(stats_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	retry_button = Button.new()
	retry_button.text = "Retry"
	retry_button.custom_minimum_size = Vector2(180, 64)
	retry_button.add_theme_font_size_override("font_size", 24)
	retry_button.pressed.connect(func() -> void: retry_requested.emit())
	row.add_child(retry_button)
	menu_button = Button.new()
	menu_button.text = "Main Menu"
	menu_button.custom_minimum_size = Vector2(180, 64)
	menu_button.add_theme_font_size_override("font_size", 24)
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	row.add_child(menu_button)
	hide()

func show_run(wave: int, kills: int) -> Dictionary:
	var rec := record_run(wave, kills)
	title_label.text = "NEW BEST" if rec.new_best else "Run over"
	stats_label.text = "Round %d  •  Kills %d\nBest round %d  •  Best kills %d" % [wave, kills, rec.best_wave, rec.best_kills]
	shown = true
	show()
	retry_button.grab_focus()
	return rec
