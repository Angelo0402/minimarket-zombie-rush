extends Control
## Responsive presentation for the existing authoritative co-op lobby.
## All network actions still belong to coop_lobby.gd.
const Chars=preload("res://characters/angelo/angelo_characters.gd")
const CYAN:=Color("#28d7de")
const TEXT:=Color("#e6f0f4")
const MUTED:=Color("#91aab8")
const BG:=Color("#08131d")
const CARD:=Color("#112532")
const LINE:=Color("#274654")
var game:Node3D
var status:Label
var timer:Label
var seat_texts:Array[Label]=[]
var seat_badges:Array[Label]=[]
var seat_cards:Array[PanelContainer]=[]
var ready_btn:Button
var back_btn:Button
var host_btn:Button
var find_btn:Button
var online_btn:Button
var preview:SubViewportContainer
var stage_viewport:SubViewport
var stage_caption:Label
var wardrobe_label:Label
var grid:GridContainer
var skin_buttons:Dictionary={}
var skin_normal:StyleBoxFlat
var skin_selected:StyleBoxFlat
var skin_disabled:StyleBoxFlat
var action_normal:StyleBoxFlat
var action_cyan:StyleBoxFlat
var action_cancel:StyleBoxFlat
var seat_open:StyleBoxFlat
var seat_taken:StyleBoxFlat
var seat_ready:StyleBoxFlat
var last_state:=""
var safe_margin:MarginContainer

func _box(bg:Color,border:Color,r:=8,m:=10,w:=1)->StyleBoxFlat:
	var sb:=StyleBoxFlat.new()
	sb.bg_color=bg
	sb.border_color=border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(r)
	sb.content_margin_left=m
	sb.content_margin_right=m
	sb.content_margin_top=m
	sb.content_margin_bottom=m
	return sb

func _label(value:String,fs:int,color:Color=TEXT)->Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

func _button(name_text:String,text_value:String,primary:=false)->Button:
	var b:=Button.new()
	b.name=name_text
	b.text=text_value
	b.custom_minimum_size=Vector2(0,54)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",22)
	b.add_theme_color_override("font_color",BG if primary else TEXT)
	b.add_theme_color_override("font_hover_color",BG if primary else TEXT)
	b.add_theme_color_override("font_pressed_color",BG if primary else TEXT)
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.add_theme_stylebox_override("normal",action_cyan if primary else action_normal)
	b.add_theme_stylebox_override("hover",action_cyan if primary else skin_selected)
	b.add_theme_stylebox_override("pressed",action_cyan if primary else skin_selected)
	b.add_theme_stylebox_override("disabled",skin_disabled)
	return b

func setup(lobby:Node3D,feedback:CanvasLayer)->void:
	game=lobby
	name="LobbyLayout"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	skin_normal=_box(Color("#10212d"),LINE,7,8)
	skin_selected=_box(Color("#133b46"),CYAN,7,8,2)
	skin_disabled=_box(Color("#0d1a24"),Color("#223641"),7,8)
	action_normal=_box(Color("#182e3b"),LINE,8,10)
	action_cyan=_box(CYAN,Color("#8cfaff"),8,10,2)
	action_cyan.shadow_color=Color(.15,.85,.88,.30); action_cyan.shadow_size=5
	action_cancel=_box(Color("#3d2525"),Color("#e8a66d"),8,10,2)
	seat_open=_box(Color("#0d1e29"),LINE,8,8)
	seat_taken=_box(CARD,Color("#315363"),8,8)
	seat_ready=_box(Color("#113039"),CYAN,8,8,2)
	var bg:=ColorRect.new()
	bg.name="Background";bg.color=BG
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin:=MarginContainer.new()
	safe_margin=margin
	margin.name="SafeArea"
	margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:margin.add_theme_constant_override("margin_"+side,24)
	for side in ["top","bottom"]:margin.add_theme_constant_override("margin_"+side,14)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",10);v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	margin.add_child(v)
	var header:=HBoxContainer.new()
	header.name="Header";header.custom_minimum_size.y=64
	header.add_theme_constant_override("separation",16);header.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(header)
	var headings:=VBoxContainer.new();headings.size_flags_horizontal=Control.SIZE_EXPAND_FILL;headings.mouse_filter=Control.MOUSE_FILTER_IGNORE
	header.add_child(headings)
	var title:=_label("ZOMBIE RUSH  /  MULTIPLAYER",32,TEXT);title.name="Title";headings.add_child(title)
	status=_label("CO-OP LOBBY",19,CYAN);status.name="Status";headings.add_child(status)
	timer=_label("",20,TEXT);timer.name="Timer";timer.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	timer.custom_minimum_size.x=238
	header.add_child(timer)
	# Retain the existing feedback button and original local-save/review panel.
	if is_instance_valid(feedback.button):
		var fb:Button=feedback.button
		fb.reparent(header,false)
		fb.name="FeedbackBtn";fb.custom_minimum_size=Vector2(148,50)
		fb.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		fb.add_theme_stylebox_override("normal",action_normal)
		fb.add_theme_stylebox_override("hover",skin_selected)
	var body:=HBoxContainer.new();body.name="LobbyBody"
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",14);body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(body)
	var seats:=VBoxContainer.new();seats.name="SeatsContainer"
	seats.custom_minimum_size.x=260;seats.size_flags_horizontal=Control.SIZE_EXPAND_FILL;seats.size_flags_stretch_ratio=.27
	seats.add_theme_constant_override("separation",8);seats.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(seats)
	seats.add_child(_label("SQUAD  /  4 SLOTS",21,CYAN))
	for i in 4:
		var c:=PanelContainer.new();c.name="Seat%d"%(i+1)
		c.custom_minimum_size.y=62;c.add_theme_stylebox_override("panel",seat_open)
		c.mouse_filter=Control.MOUSE_FILTER_IGNORE
		seats.add_child(c)
		var row:=HBoxContainer.new();row.add_theme_constant_override("separation",9);row.mouse_filter=Control.MOUSE_FILTER_IGNORE;c.add_child(row)
		var slot:=_label("%02d"%(i+1),23,CYAN);slot.custom_minimum_size.x=36;row.add_child(slot)
		var details:=VBoxContainer.new();details.size_flags_horizontal=Control.SIZE_EXPAND_FILL;details.mouse_filter=Control.MOUSE_FILTER_IGNORE;details.add_theme_constant_override("separation",1);row.add_child(details)
		var who:=_label("OPEN SLOT",21,TEXT);who.name="SeatLabel";details.add_child(who)
		var badge:=_label("Waiting for player",16,MUTED);badge.name="SeatStatus";details.add_child(badge)
		seat_cards.append(c);seat_texts.append(who);seat_badges.append(badge)
	var stage:=Control.new();stage.name="Stage"
	stage.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stage.size_flags_vertical=Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio=.67;stage.custom_minimum_size=Vector2(320,220);stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(stage)
	var platform:=Panel.new();platform.name="Platform";platform.mouse_filter=Control.MOUSE_FILTER_IGNORE
	platform.add_theme_stylebox_override("panel",_box(Color("#10212d"),LINE,13,4,2))
	stage.add_child(platform);platform.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview=SubViewportContainer.new();preview.name="CharacterPreview"
	preview.stretch=true;preview.mouse_filter=Control.MOUSE_FILTER_STOP
	stage.add_child(preview);preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.offset_left=4;preview.offset_right=-4;preview.offset_top=4;preview.offset_bottom=-4
	stage_viewport=SubViewport.new();stage_viewport.name="SubViewport"
	stage_viewport.own_world_3d=true;stage_viewport.gui_disable_input=true;stage_viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	preview.add_child(stage_viewport)
	preview.gui_input.connect(_rotate)
	stage_caption=_label("SELECTED OPERATOR",18,CYAN);stage_caption.name="StageCaption"
	stage.add_child(stage_caption);stage_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	stage_caption.offset_left=18;stage_caption.offset_right=-18;stage_caption.offset_top=-35;stage_caption.offset_bottom=-8
	var actions:=VBoxContainer.new();actions.name="Actions";actions.custom_minimum_size.x=206
	actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.size_flags_stretch_ratio=.24;actions.add_theme_constant_override("separation",9);actions.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(actions);actions.add_child(_label("SESSION",21,CYAN))
	host_btn=_button("HostBtn","HOST");host_btn.pressed.connect(game._start_host);actions.add_child(host_btn)
	find_btn=_button("FindBtn","FIND MATCH WI-FI");find_btn.pressed.connect(game._start_find);actions.add_child(find_btn)
	online_btn=_button("OnlineBtn","FIND MATCH ONLINE");online_btn.pressed.connect(game._start_online);actions.add_child(online_btn)
	ready_btn=_button("ReadyBtn","READY",true);ready_btn.pressed.connect(game._toggle_ready);actions.add_child(ready_btn)
	var spacer:=Control.new();spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL;spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE;actions.add_child(spacer)
	back_btn=_button("BackBtn","BACK");back_btn.pressed.connect(game._back_to_title);actions.add_child(back_btn)
	var wp:=VBoxContainer.new();wp.name="WardrobePanel";wp.add_theme_constant_override("separation",6);wp.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(wp)
	wardrobe_label=_label("WARDROBE  /  CHOOSE YOUR SURVIVOR",21,CYAN);wardrobe_label.name="InfoLabel";wp.add_child(wardrobe_label)
	var scroll:=ScrollContainer.new();scroll.name="WardrobeScroll";scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y=60;wp.add_child(scroll)
	grid=GridContainer.new();grid.name="SkinsGrid";grid.columns=5;grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",8);grid.add_theme_constant_override("v_separation",8);scroll.add_child(grid)
	for id in Chars.PLAYABLE_IDS:
		var b:=Button.new();b.name="Skin_"+id;b.text=Chars.NAMES[id]
		b.set_meta("character_id",id);b.toggle_mode=true;b.focus_mode=Control.FOCUS_NONE
		b.custom_minimum_size=Vector2(0,52);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",20);b.add_theme_color_override("font_color",TEXT);b.add_theme_color_override("font_disabled_color",MUTED)
		b.add_theme_stylebox_override("normal",skin_normal);b.add_theme_stylebox_override("hover",skin_selected);b.add_theme_stylebox_override("pressed",skin_selected);b.add_theme_stylebox_override("disabled",skin_disabled)
		b.pressed.connect(game._choose_character.bind(id));grid.add_child(b);skin_buttons[id]=b
	resized.connect(_reflow)
	_reflow()
	host_btn.visible=game.from_menu;find_btn.visible=game.from_menu;online_btn.visible=game.from_menu

func _reflow()->void:
	if not is_instance_valid(grid):return
	grid.columns=5 if size.x>=1000 else 3
	if OS.has_feature("mobile") and is_instance_valid(safe_margin):
		var safe:Rect2i=DisplayServer.get_display_safe_area()
		var window:Vector2i=DisplayServer.window_get_size()
		if safe.has_area() and window.x>0 and window.y>0:
			var ratio:=size/Vector2(window)
			safe_margin.add_theme_constant_override("margin_left",maxi(24,ceili(safe.position.x*ratio.x)+12))
			safe_margin.add_theme_constant_override("margin_right",maxi(24,ceili((window.x-safe.end.x)*ratio.x)+12))
			safe_margin.add_theme_constant_override("margin_top",maxi(14,ceili(safe.position.y*ratio.y)+9))
			safe_margin.add_theme_constant_override("margin_bottom",maxi(14,ceili((window.y-safe.end.y)*ratio.y)+9))

func _rotate(event:InputEvent)->void:
	# Godot's touch-to-mouse emulation is already enabled by the project.
	# One drag input owner prevents duplicate touch/mouse rotations.
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		for a in game.avatars:
			if is_instance_valid(a) and a.visible:a.rotation.y+=event.relative.x*.012
		accept_event()

func sync(session,selected:String,own:Dictionary)->void:
	var state_key:=JSON.stringify([session.phase,session.seats,selected,own])
	if state_key==last_state:return
	last_state=state_key
	for i in 4:
		var occupied:bool=i<session.seats.size()
		var seat:Dictionary=session.seats[i] if occupied else {}
		var is_ready:bool=bool(seat.get("ready",false))
		var mine:bool=occupied and not own.is_empty() and seat.get("peer",-2)==own.get("peer",-1)
		seat_cards[i].add_theme_stylebox_override("panel",seat_ready if is_ready else seat_taken if occupied else seat_open)
		var id:=String(seat.get("character",""))
		seat_texts[i].text=String(Chars.NAMES.get(id,id))+("  (YOU)" if mine else "") if occupied else "OPEN SLOT"
		seat_badges[i].text=("READY" if is_ready else "NOT READY") if occupied else "Waiting for player"
		seat_badges[i].add_theme_color_override("font_color",CYAN if is_ready else MUTED)
	var joined:=not own.is_empty()
	var ready:bool=bool(own.get("ready",false))
	var lobby_phase:bool=session.phase=="lobby"
	ready_btn.disabled=not joined or not lobby_phase
	ready_btn.text="CANCEL" if ready and lobby_phase else "READY"
	ready_btn.add_theme_stylebox_override("normal",action_cancel if ready else action_cyan)
	ready_btn.add_theme_stylebox_override("pressed",action_cancel if ready else action_cyan)
	ready_btn.add_theme_stylebox_override("hover",action_cancel if ready else action_cyan)
	ready_btn.add_theme_color_override("font_color",TEXT if ready else BG)
	ready_btn.add_theme_color_override("font_hover_color",TEXT if ready else BG)
	ready_btn.add_theme_color_override("font_pressed_color",TEXT if ready else BG)
	for id in skin_buttons:
		var b:Button=skin_buttons[id]
		var taken:=false
		for seat in session.seats:
			if String(seat.get("character",""))==id and (not joined or seat.get("peer",-2)!=own.get("peer",-1)):
				taken=true;break
		b.set_pressed_no_signal(id==selected)
		b.disabled=not lobby_phase or ready or taken
		b.text=String(Chars.NAMES[id])+("  ✓" if id==selected else "")
		b.add_theme_stylebox_override("normal",skin_selected if id==selected else skin_normal)
		b.add_theme_stylebox_override("disabled",skin_selected if id==selected else skin_disabled)
		b.add_theme_color_override("font_color",CYAN if id==selected else TEXT)
	wardrobe_label.text="WARDROBE  /  "+String(Chars.NAMES.get(selected,selected))+( "  •  READY LOCKED" if ready else "")
	stage_caption.text="SELECTED: "+String(Chars.NAMES.get(selected,selected))+"   •   DRAG TO ROTATE"
