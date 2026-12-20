extends RefCounted
## Bloque8 Arte PRUEBA: one shared menu/wardrobe look, same language as the
## bloque5 HD HUD (dark glass plate, thin cyan edge, gold primary action).
## Title, pause, settings and wardrobe all style through here so the menus
## never drift into four different default-theme looks again.

const GLASS := Color("#101c26d9")
const GLASS_HOVER := Color("#1b3042e6")
const GLASS_PRESSED := Color("#274b66f2")
const EDGE := Color("#9fd8e8aa")
const EDGE_BRIGHT := Color("#c9f2ff")
const GOLD := Color("#ffcd72")
const GOLD_HOVER := Color("#ffe09a")
const GOLD_PRESSED := Color("#e8a93d")
const INK := Color("#1a1408")
const TEXT := Color("#f7faf4")
const DIM := Color("#a9c6d4")

static func _plate(fill: Color, border: Color, width: int = 2,
		accent_left: bool = false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = border
	st.set_border_width_all(width)
	if accent_left:
		st.border_width_left = 7
	st.set_corner_radius_all(14)
	st.set_content_margin_all(14.0)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0, 3)
	return st

## Glass button; primary=true is the gold call-to-action (PLAY / Resume).
static func style_button(b: BaseButton, primary: bool = false) -> void:
	if primary:
		b.add_theme_stylebox_override("normal", _plate(GOLD, GOLD_HOVER, 2, true))
		b.add_theme_stylebox_override("hover", _plate(GOLD_HOVER, Color.WHITE, 2, true))
		b.add_theme_stylebox_override("pressed", _plate(GOLD_PRESSED, GOLD, 2, true))
		b.add_theme_stylebox_override("focus", _plate(GOLD, Color.WHITE, 3, true))
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
		b.add_theme_color_override("font_focus_color", INK)
	else:
		b.add_theme_stylebox_override("normal", _plate(GLASS, EDGE, 2, true))
		b.add_theme_stylebox_override("hover", _plate(GLASS_HOVER, EDGE_BRIGHT, 2, true))
		b.add_theme_stylebox_override("pressed", _plate(GLASS_PRESSED, GOLD, 2, true))
		b.add_theme_stylebox_override("focus", _plate(GLASS_HOVER, GOLD, 3, true))
		b.add_theme_color_override("font_color", TEXT)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color("#ffe49e"))
		b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_stylebox_override("disabled",
		_plate(Color("#101c2680"), Color("#9fd8e855"), 2, true))
	b.add_theme_color_override("font_disabled_color", Color("#8fa8b5"))

## Selected toggle (wardrobe slot tabs): gold fill so the active slot reads
## at a glance on a phone, same gold as the primary action.
static func style_selected_toggle(b: BaseButton) -> void:
	b.add_theme_stylebox_override("pressed", _plate(GOLD, GOLD_HOVER, 2))
	b.add_theme_stylebox_override("hover_pressed", _plate(GOLD_HOVER, Color.WHITE, 2))
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)

static func style_card(p: PanelContainer) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#0d1622e8")
	st.border_color = EDGE
	st.set_border_width_all(2)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(12.0)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 12
	st.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", st)

static func style_label(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("#10162a"))
	l.add_theme_constant_override("outline_size", 6)

static func style_slider(s: HSlider, tint: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#0b141fb8")
	track.border_color = Color("#9fd8e866")
	track.set_border_width_all(1)
	track.set_corner_radius_all(7)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	s.add_theme_stylebox_override("slider", track)
	var filled := StyleBoxFlat.new()
	filled.bg_color = tint
	filled.set_corner_radius_all(7)
	filled.content_margin_top = 6.0
	filled.content_margin_bottom = 6.0
	s.add_theme_stylebox_override("grabber_area", filled)
	var filled_hi := filled.duplicate() as StyleBoxFlat
	filled_hi.bg_color = tint.lightened(0.25)
	s.add_theme_stylebox_override("grabber_area_highlight", filled_hi)

static func style_line_edit(e: LineEdit) -> void:
	e.add_theme_stylebox_override("normal", _plate(GLASS, EDGE))
	e.add_theme_stylebox_override("focus", _plate(GLASS_HOVER, GOLD, 3))
	e.add_theme_color_override("font_color", TEXT)
	e.add_theme_color_override("font_placeholder_color", DIM)
	e.add_theme_color_override("caret_color", GOLD)
