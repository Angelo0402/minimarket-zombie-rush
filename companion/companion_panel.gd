extends CanvasLayer
class_name CompanionPanel
## Panel companion PRUEBA (módulo aditivo, inspiración Lumina).
## No toca el HUD existente (lane Dot): se instancia aparte y solo escucha API.
## Uso: add_child(CompanionPanel.new()) y luego set_order/add_log/set_kills/set_money.
## Sin letras grandes flotantes: panel pequeño, esquina superior derecha, fuente chica.

const ORDERS: Array[String] = ["FOLLOW", "HOLD", "REVIVE", "ATTACK"]
const ORDER_COLORS := {
	"FOLLOW": Color(0.45, 0.85, 0.80),
	"HOLD": Color(0.95, 0.75, 0.40),
	"REVIVE": Color(0.55, 0.90, 0.55),
	"ATTACK": Color(0.95, 0.45, 0.40),
}
const MAX_LOG := 4
const PANEL_WIDTH := 224.0
const MARGIN := 12.0

var _order: String = "FOLLOW"
var _kills: int = 0
var _money: int = 0
var _log: Array[String] = []
var _started_msec: int = 0

var _order_label: Label
var _stats_label: Label
var _log_label: Label


func _init() -> void:
	layer = 10
	_started_msec = Time.get_ticks_msec()


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.name = "CompanionPanelBox"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Esquina superior derecha, tamaño fijo esencial.
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -PANEL_WIDTH - MARGIN
	panel.offset_right = -MARGIN
	panel.offset_top = MARGIN
	panel.offset_bottom = MARGIN + 142.0  # alto fijo esencial, no salta con el log
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_END

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.78)
	style.border_color = Color(1.0, 1.0, 1.0, 0.14)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var title := _make_label("COMPANION", 11, Color(1.0, 1.0, 1.0, 0.45))
	box.add_child(title)

	_order_label = _make_label("", 15, Color.WHITE)
	box.add_child(_order_label)

	_stats_label = _make_label("", 13, Color(1.0, 1.0, 1.0, 0.85))
	box.add_child(_stats_label)

	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.add_theme_stylebox_override("separator", _sep_style())
	box.add_child(sep)

	_log_label = _make_label("", 12, Color(1.0, 1.0, 1.0, 0.55))
	_log_label.custom_minimum_size.y = 62.0  # 4 líneas fijas: el panel no salta
	box.add_child(_log_label)

	_refresh()


## Orden actual. Acepta "FOLLOW"/"HOLD"/"REVIVE"/"ATTACK" (o índice 0-3).
## Orden inválida se ignora (no rompe el panel ni inventa estado).
func set_order(order: Variant) -> void:
	var name := ""
	if order is int:
		if order >= 0 and order < ORDERS.size():
			name = ORDERS[order]
	elif order is String or order is StringName:
		name = str(order).strip_edges().to_upper()
	if name in ORDERS:
		_order = name
		_refresh()


## Agrega una línea al log con timestamp mm:ss desde que nació el panel.
## Solo quedan las últimas 4.
func add_log(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty():
		return
	_log.append("[%s] %s" % [_stamp(), clean])
	while _log.size() > MAX_LOG:
		_log.pop_front()
	_refresh()


func set_kills(kills: int) -> void:
	_kills = maxi(0, kills)
	_refresh()


## Dinero propio del companion (no el del jugador).
func set_money(money: int) -> void:
	_money = maxi(0, money)
	_refresh()


func _refresh() -> void:
	if _order_label == null:
		return  # API llamada antes de _ready: el estado ya quedó guardado.
	_order_label.text = "ORDER  " + _order
	_order_label.add_theme_color_override("font_color", ORDER_COLORS[_order])
	_stats_label.text = "Kills %d    $%d" % [_kills, _money]
	_log_label.text = "\n".join(PackedStringArray(_log))


func _stamp() -> String:
	var secs := int((Time.get_ticks_msec() - _started_msec) / 1000)
	return "%02d:%02d" % [secs / 60, secs % 60]


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _sep_style() -> StyleBoxLine:
	var line := StyleBoxLine.new()
	line.color = Color(1.0, 1.0, 1.0, 0.12)
	line.thickness = 1
	return line
