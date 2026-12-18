extends "res://levels/shop_interactions.gd"

const FIRST_AID := preload("res://levels/west_first_aid.gd")
const CLAIMED := &"riverfront_aid_claimed"
const TARGET := Vector3(17.0, 1.18, 216.0)
const LABEL := "FIRST AID"
var invalid_press := false
var stock: Label3D

static func attach(g) -> Node3D:
	var n := new()
	n.name = "RiverfrontAid"
	n.game = g
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	g.add_child(n)
	n.build()
	return n

func build() -> void:
	prompt = Control.new()
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.draw.connect(draw_prompt)
	prompt.hide()
	stock = Label3D.new()
	stock.name = "ShelfStock"
	stock.position = Vector3(18.60, 1.65, 216.0)
	stock.rotation.y = -PI / 2.0
	stock.pixel_size = 0.0030
	stock.font_size = 28
	add_child(stock)
	refresh_stock()

func refresh_stock() -> void:
	var claimed := bool(get_tree().get_meta(CLAIMED, false))
	stock.text = "FIRST AID  /  EMPTY" if claimed else "FIRST AID  /  IN STOCK"
	stock.modulate = Color("#b4a29d") if claimed else Color("#baf8d1")

func blocked() -> bool:
	return super.blocked() or game.health >= 100 or bool(get_tree().get_meta(CLAIMED, false)) or is_instance_valid(game.chest)

func update_prompt() -> void:
	shown = false
	if not blocked():
		var p: Vector3 = game.player.global_position
		var start := p + Vector3.UP * 1.3
		var offset := TARGET - start
		var facing := Basis(Vector3.UP, game.yaw) * Vector3.FORWARD
		if offset.length() <= 2.65 and (game.top_down or offset.length_squared() < 0.07 or facing.dot(offset.normalized()) >= 0.45) and not game.camera.is_position_behind(TARGET):
			var clear := true
			for wall: AABB in game.map_boxes:
				if wall.intersects_segment(start, TARGET) != null:
					clear = false
					break
			if clear:
				var screen: Vector2 = game.camera.unproject_position(TARGET)
				var bounds := get_viewport().get_visible_rect().size
				if Rect2(Vector2(22, 22), bounds - Vector2(44, 44)).has_point(screen) and screen.y < bounds.y - 185:
					var w := ThemeDB.fallback_font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 68
					point = Vector2(clampf(screen.x, 21, bounds.x - w - 24), clampf(screen.y, 70, bounds.y - 198))
					hit_rect = Rect2(point - Vector2(10, 31), Vector2(w + 17, 62))
					shown = true
	if (finger >= 0 or mouse_down) and not shown:
		invalid_press = true
	prompt.visible = shown
	if shown:
		prompt.queue_redraw()

func draw_prompt() -> void:
	if not shown:
		return
	var font := ThemeDB.fallback_font
	prompt.draw_circle(point + Vector2(21, 2), 25, Color(0, 0, 0, 0.8), true, -1, true)
	prompt.draw_circle(point + Vector2(21, 0), 22, Color("#fffdf8"), true, -1, true)
	prompt.draw_string(font, point + Vector2(13, 9), "Y", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#222631"))
	var at := point + Vector2(55, 10)
	prompt.draw_string_outline(font, at, LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, 7, Color(0.025, 0.025, 0.03, 0.93))
	prompt.draw_string(font, at, LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, Color.WHITE)

func interact() -> void:
	if invalid_press or blocked():
		return
	var healed := mini(FIRST_AID.RECOVERY, 100 - int(game.health))
	get_tree().set_meta(CLAIMED, true)
	game.health += healed
	game.announce("FIRST AID  +%d HEALTH" % healed, 1.5)
	game.refresh()
	refresh_stock()
	update_prompt()

func handle(e: InputEvent) -> bool:
	if finger < 0 and not mouse_down:
		invalid_press = false
	if (e is InputEventScreenDrag and e.index == finger) or (e is InputEventMouseMotion and mouse_down):
		if not hit_rect.has_point(e.position):
			invalid_press = true
		return true
	if e is InputEventScreenTouch and e.pressed and (e.index == game.touch_id or e.index == game.look_id or e.index == game.shoot_touch):
		return false
	if e is InputEventScreenTouch and e.index == finger and (not e.pressed or e.canceled):
		update_prompt()
	if e is InputEventMouseButton and not e.pressed and mouse_down:
		update_prompt()
	return super.handle(e)
