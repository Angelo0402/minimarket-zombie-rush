extends CanvasLayer
## Salto de escenarios QA (Lauren 7, asiento Gameplay). Debug only.
## Autoload LaurenScenarioJump registrado en project.godot (ok Angelo 2026-12-29).
## No toca main.gd ni HUD. F3 abre/cierra un panel minimo (sin letras grandes
## flotantes). Aplica wave+money con set defensivo sobre la escena actual
## (nombres reales main.gd: var wave, var money, func start_wave()) y llama
## start_wave() si existe. weapons/doors solo se reportan: main.gd no expone
## API para equipar/abrir, no se inventa una.

const SCENARIOS_PATH := "res://tools/lauren7/scenarios/scenarios.json"

var _panel: PanelContainer
var _status: Label
var _scenarios: Array = []


func _ready() -> void:
	if not OS.is_debug_build():
		set_process_unhandled_input(false)
		return
	layer = 90
	_load_scenarios()
	_build_panel()
	_panel.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F3:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _load_scenarios() -> void:
	if not FileAccess.file_exists(SCENARIOS_PATH):
		push_warning("ScenarioJump: no existe " + SCENARIOS_PATH)
		return
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(SCENARIOS_PATH))
	if parsed is Dictionary:
		_scenarios = parsed.get("scenarios", [])


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(12, 12)
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Escenarios QA (F3)"
	title.add_theme_font_size_override("font_size", 13)
	box.add_child(title)
	for sc: Dictionary in _scenarios:
		var btn := Button.new()
		btn.text = "%s  r%d  $%d" % [sc.get("name", sc.get("id", "?")),
			int(sc.get("wave", 1)), int(sc.get("money", 0))]
		btn.add_theme_font_size_override("font_size", 13)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_apply.bind(sc))
		box.add_child(btn)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(260, 0)
	box.add_child(_status)


func _apply(sc: Dictionary) -> void:
	var game: Node = get_tree().current_scene
	if game == null:
		_status.text = "Sin escena actual."
		return
	var applied: Array[String] = []
	if "wave" in game:
		game.set("wave", int(sc.get("wave", 1)))
		applied.append("wave=%d" % int(sc.get("wave", 1)))
	if "money" in game:
		game.set("money", int(sc.get("money", 0)))
		applied.append("money=%d" % int(sc.get("money", 0)))
	# weapons/doors: sin API real en main.gd, solo referencia en el reporte.
	applied.append("weapons=%s (manual)" % str(sc.get("weapons", [])))
	applied.append("doors=%s (manual)" % str(sc.get("doors", [])))
	if game.has_method("start_wave"):
		game.call("start_wave")
		applied.append("start_wave()")
	else:
		applied.append("sin start_wave()")
	_status.text = "%s: %s" % [sc.get("id", "?"), ", ".join(applied)]
	print("ScenarioJump ", _status.text)
	_panel.hide()
