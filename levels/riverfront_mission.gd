extends "res://levels/shop_interactions.gd"

const KEY := &"riverfront_route_phase"
const TARGET := Vector3(-13.06, 1.25, 210.65)
const RETURN := Vector3(-14.0, 1.25, 175.80)
var invalid_press := false
var tag: Label3D
var stock: Label3D
var card: MeshInstance3D

func phase() -> int:
	return int(get_tree().get_meta(KEY, 0))

func target() -> Vector3:
	return RETURN if phase() == 1 else TARGET

func words() -> String:
	return "FILE R4 TAG" if phase() == 1 else "TAKE R4 TAG"

func objective() -> String:
	return "OPTIONAL: FILE THE R4 TAG AT RIVERA TRANSIT (DOWNTOWN)" if phase() == 1 else ""

static func attach(g) -> Node3D:
	var n := new()
	n.name = "RiverfrontMission"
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
	tag = plaque(TARGET, "R4 ROUTE TAG")
	stock = plaque(RETURN, "RIVERA TRANSIT DROP BOX")
	var steel: Material = game.mat(Color("#304d5e"), 0.75, 0.1)
	var amber: Material = game.mat(Color("#ffcc75"), 0.55, 0.2)
	card = game.box(self, TARGET, Vector3(0.19,0.30,0.045), amber)
	game.box(self, RETURN, Vector3(0.62,0.44,0.40), steel)
	game.box(self, RETURN + Vector3(0,0.15,-0.209), Vector3(0.30,0.035,0.023), amber)
	refresh_stock()

func plaque(at: Vector3, title: String) -> Label3D:
	var label := Label3D.new()
	label.position = at + Vector3.UP * 0.40
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = title
	label.pixel_size = 0.0042
	label.font_size = 29
	label.outline_size = 6
	add_child(label)
	return label

func refresh_stock() -> void:
	tag.visible = phase() == 0
	card.visible = phase() == 0
	stock.text = ["R4 DROP BOX / AWAITING TAG","R4 DROP BOX / READY","R4 ROUTE / FILED"][phase()]
	stock.modulate = Color("#ffd786") if phase() == 1 else Color("#badcca")

func blocked() -> bool:
	return super.blocked() or phase() >= 2

func update_prompt() -> void:
	shown = false
	if not blocked():
		var p: Vector3 = game.player.global_position
		var start := p + Vector3.UP * 1.3
		var anchor := target()
		var offset := anchor - start
		var facing := Basis(Vector3.UP, game.yaw) * Vector3.FORWARD
		if offset.length() <= 2.65 and (game.top_down or offset.length_squared() < 0.07 or facing.dot(offset.normalized()) >= 0.45) and not game.camera.is_position_behind(anchor):
			var clear := true
			for wall: AABB in game.map_boxes:
				if wall.intersects_segment(start, anchor) != null:
					clear = false
					break
			if clear:
				var screen: Vector2 = game.camera.unproject_position(anchor)
				var bounds := get_viewport().get_visible_rect().size
				if Rect2(Vector2(22, 22), bounds - Vector2(44, 44)).has_point(screen) and screen.y < bounds.y - 185:
					var w := ThemeDB.fallback_font.get_string_size(words(), HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 68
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
	prompt.draw_string_outline(font, at, words(), HORIZONTAL_ALIGNMENT_LEFT, -1, 31, 7, Color(0.025, 0.025, 0.03, 0.93))
	prompt.draw_string(font, at, words(), HORIZONTAL_ALIGNMENT_LEFT, -1, 31, Color.WHITE)

func interact() -> void:
	if invalid_press or blocked():
		return
	get_tree().set_meta(KEY, phase() + 1)
	game.announce("R4 TAG FOUND  •  RETURN TO RIVERA TRANSIT" if phase() == 1 else "R4 ROUTE FILED  •  OPTIONAL COMPLETE", 2.6)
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
