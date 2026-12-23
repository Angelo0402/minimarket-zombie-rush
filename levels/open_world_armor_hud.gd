extends Control
## Passive status strip: no input, damage authority or independent HUD canvas.
var current:=0
var capacity:=40

static func attach(hud:Control)->Control:
	var strip=load("res://levels/open_world_armor_hud.gd").new()
	strip.name="ArmorStrip"
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.focus_mode=Control.FOCUS_NONE
	hud.add_child(strip)
	hud.draw.connect(strip.queue_redraw)
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return strip

func sync(value:int,limit:int)->void:
	var bounded:=clampi(value,0,maxi(0,limit))
	if current!=bounded or capacity!=limit:
		current=bounded
		capacity=limit
		queue_redraw()

func _draw()->void:
	if current<=0 or capacity<=0 or get_parent().get("hidden_by_mode"): return
	var left:=28.0
	if DisplayServer.get_name()!="headless" and OS.has_feature("mobile"):
		var area:=DisplayServer.get_display_safe_area()
		var width:=DisplayServer.window_get_size().x
		if area.has_area() and width>0:
			left=maxf(left,float(area.position.x)*size.x/float(width)+18.0)
	# Clean HUD: HP bar ends at y=79; armor strip sits just below it.
	var at:=Vector2(left,82)
	draw_rect(Rect2(at,Vector2(168,8)),Color("#142839"))
	draw_rect(Rect2(at,Vector2(168.0*current/capacity,8)),Color("#50bcff"))
	draw_rect(Rect2(at,Vector2(168,8)),Color("#a1d9ffaa"),false,1.0)
