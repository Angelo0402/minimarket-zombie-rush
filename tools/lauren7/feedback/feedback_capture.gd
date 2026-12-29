extends CanvasLayer
## FeedbackCapture (nota Lauren 1, asiento Sesión/Red).
##
## Autoload LaurenFeedback registrado en project.godot (ok Angelo 2026-12-29).
##
## F2 abre una nota. El screenshot se toma ANTES de mostrar el panel, para que
## la foto sea gameplay limpio. Al guardar escribe JSON+PNG en user://feedback/
## con nota, timestamp, posición del jugador, estado (wave/round/money/health
## leídos por get() defensivo del nodo principal) y worker destino según
## keywords. La tabla de rutas es la misma que feedback_router.py: si cambia
## una, cambia la otra (check_feedback.py lo verifica).

const SAVE_DIR := "user://feedback"

# Orden = prioridad: la primera ruta con keyword presente gana.
const ROUTES := [
	{"worker": "Arte/Mundo", "keywords": ["arte", "modelo", "textura", "malla", "mesh", "visual", "grafico"]},
	{"worker": "Optimización", "keywords": ["fps", "lag", "rendimiento", "tiron", "stutter", "frame", "optimizacion"]},
	{"worker": "Feel/Sonido", "keywords": ["sonido", "audio", "musica", "volumen", "sfx"]},
	{"worker": "Sesión/Red", "keywords": ["red", "coop", "multijugador", "conexion", "servidor", "ping", "lobby", "sesion", "online", "desconect"]},
	{"worker": "Gameplay", "keywords": ["gameplay", "jugabilidad", "puerta", "arma", "zombie", "ronda", "perk", "ventana", "tabla", "municion", "recarga", "dano"]},
]
const DEFAULT_WORKER := "Chief/QA"

var _panel: PanelContainer
var _note_edit: TextEdit
var _status: Label
var _pending_image: Image
var _open := false
var _capturing := false
var _was_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 128
	_build_ui()
	_panel.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			get_viewport().set_input_as_handled()
			if _open:
				_close()
			else:
				_open_note()
		elif event.keycode == KEY_ESCAPE and _open:
			get_viewport().set_input_as_handled()
			_close()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(520, 0)
	_panel.position = Vector2(-260, -170)
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Nota de feedback"
	vbox.add_child(title)

	_note_edit = TextEdit.new()
	_note_edit.placeholder_text = "Qué viste? Ej: mucho lag en la calle / el modelo se ve feo"
	_note_edit.custom_minimum_size = Vector2(488, 120)
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	vbox.add_child(_note_edit)

	_status = Label.new()
	_status.text = "Screenshot ya tomado. Guardar escribe JSON+PNG en user://feedback/"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	vbox.add_child(buttons)

	var cancel := Button.new()
	cancel.text = "Cancelar (Esc)"
	cancel.pressed.connect(_close)
	buttons.add_child(cancel)

	var save := Button.new()
	save.text = "Guardar"
	save.pressed.connect(_on_save)
	buttons.add_child(save)


func _open_note() -> void:
	if _capturing:
		return
	_capturing = true
	# Foto primero, panel después: el screenshot no lleva la UI de la nota.
	await RenderingServer.frame_post_draw
	_pending_image = get_viewport().get_texture().get_image()
	_capturing = false
	_was_paused = get_tree().paused
	get_tree().paused = true
	_note_edit.text = ""
	_status.text = "Screenshot ya tomado. Guardar escribe JSON+PNG en user://feedback/"
	_panel.visible = true
	_open = true
	_note_edit.grab_focus()


func _close() -> void:
	_panel.visible = false
	_open = false
	_pending_image = null
	get_tree().paused = _was_paused


func _on_save() -> void:
	var note := _note_edit.text.strip_edges()
	if note.is_empty():
		_status.text = "Escribe la nota primero."
		return

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

	var dt := Time.get_datetime_dict_from_system()
	var stamp := "%04d%02d%02d_%02d%02d%02d_%03d" % [
		dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second,
		Time.get_ticks_msec() % 1000,
	]
	var base := "feedback_" + stamp

	var screenshot_name: Variant = null
	if _pending_image != null:
		var png_name := base + ".png"
		if _pending_image.save_png(SAVE_DIR + "/" + png_name) == OK:
			screenshot_name = png_name

	var worker := classify_note(note)
	var main: Node = get_tree().current_scene
	var report := {
		"version": 1,
		"note": note,
		"worker": worker,
		"timestamp": "%04d-%02d-%02dT%02d:%02d:%02d" % [
			dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second,
		],
		"unix_time": Time.get_unix_time_from_system(),
		"screenshot": screenshot_name,
		"player_position": _player_position(),
		"state": _read_state(main),
		"scene": main.scene_file_path if main != null else null,
	}

	var json_name := base + ".json"
	var file := FileAccess.open(SAVE_DIR + "/" + json_name, FileAccess.WRITE)
	if file == null:
		_status.text = "No pude escribir en " + SAVE_DIR
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.close()

	_status.text = "Guardado → " + worker + " (" + json_name + ")"
	_pending_image = null
	await get_tree().create_timer(0.9).timeout
	if _open:
		_close()


## Ruta según keywords. Misma lógica que feedback_router.classify().
static func classify_note(note: String) -> String:
	var tokens := _tokens(note)
	for route in ROUTES:
		for keyword in route.keywords:
			for token in tokens:
				# Keyword corta (red, lag, fps) exige token exacto: "redondo"
				# no es red. Las largas aceptan prefijo: modelos→modelo.
				if token == keyword or (keyword.length() > 3 and token.begins_with(keyword)):
					return route.worker
	return DEFAULT_WORKER


static func _tokens(text: String) -> Array:
	var normalized := text.to_lower().replace("-", "")
	var accents := {
		"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n",
	}
	for accented in accents:
		normalized = normalized.replace(accented, accents[accented])
	var tokens: Array = []
	var regex := RegEx.new()
	regex.compile("[a-z0-9]+")
	for found in regex.search_all(normalized):
		tokens.append(found.get_string())
	return tokens


## Estado del nodo principal, defensivo: propiedad ausente = null, nunca error.
func _read_state(main: Node) -> Dictionary:
	var state := {"wave": null, "round": null, "money": null, "health": null}
	if main == null:
		return state
	state.wave = _get_first(main, ["wave", "current_wave"])
	state.round = _get_first(main, ["round", "current_round"])
	if state.round == null:
		state.round = state.wave
	state.money = _get_first(main, ["money", "player_money", "cash", "points"])
	state.health = _get_first(main, ["health", "player_health", "hp"])
	return state


func _get_first(node: Node, names: Array) -> Variant:
	for prop in names:
		if prop in node:
			var value: Variant = node.get(prop)
			if value != null:
				return value
	return null


func _player_position() -> Variant:
	var player := _find_player()
	if player == null:
		return null
	var pos := player.global_position
	return {"x": pos.x, "y": pos.y, "z": pos.z}


## Grupo "player" primero; si no, la var player del nodo principal; si no,
## un hijo llamado Player/player. Sin jugador (menú, lobby) = null.
func _find_player() -> Node3D:
	var grouped := get_tree().get_first_node_in_group("player")
	if grouped is Node3D:
		return grouped
	var main: Node = get_tree().current_scene
	if main == null:
		return null
	if "player" in main:
		var candidate: Variant = main.get("player")
		if candidate is Node3D and is_instance_valid(candidate):
			return candidate
	for candidate_name in ["Player", "player"]:
		var found := main.find_child(candidate_name, true, false)
		if found is Node3D:
			return found
	return null
