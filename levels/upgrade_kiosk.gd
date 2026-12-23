extends CanvasLayer

const ReferenceKioskArt=preload("res://levels/reference_kiosk_art.gd")
const Arsenal=preload("res://arsenal_weapons.gd")
const ARSENAL_ORDER:=["sniper","smg","burst_rifle","heavy_rifle"]
const ARSENAL_TINT:={"sniper":"#8ce2ed","smg":"#fac286","burst_rifle":"#bbadff","heavy_rifle":"#fbb59e"}
const POS:=Vector3(-10,0,10.8)
const COST:={"minigun":30,"flame":40,"rapid":25,"extended_mag":18,"quick_reload":22,"coin_magnet":16}
const TITLE:={"minigun":"MINIGUN","flame":"FLAMETHROWER","rapid":"RAPID FIRE","extended_mag":"EXTENDED MAG","quick_reload":"QUICK RELOAD","coin_magnet":"COIN MAGNET"}
const DESC:={"minigun":"Sustained fire","flame":"Close-range attack","rapid":"Pistol and rifle","extended_mag":"Rifle +3 on refill","quick_reload":"Auto-loads empty pistol","coin_magnet":"Wider coin pickup"}
const TINT:={"minigun":"#69ddff","flame":"#ff9b79","rapid":"#ffa0e5","extended_mag":"#ffd58d","quick_reload":"#a9ffd6","coin_magnet":"#ffe288"}
const Preview:=preload("res://levels/upgrade_shop_preview.gd")
var inspection:=false
var selected_offer:=""
var preview:SubViewportContainer
var offer_info:Label
var preview_hint:Label
var buy_button:Button
var game
var action:Button
var menu:ColorRect
var balance:Label
var notice:Label
var cards:Dictionary={}
var opened:=false
var upgrades_page:VBoxContainer
var arsenal_page:VBoxContainer
var upgrades_tab:Button
var arsenal_tab:Button
var current_page:="upgrades"
# Night mode is a temporary run-only intermission, not a physical kiosk.
const NIGHT_SHOP_SECONDS:=12.0
var night_intermission:=false
var continue_button:Button
var back_button:Button
var countdown:Label
var offered_wave:=-1
var shopped_wave:=-1
var touch_owner:=-1
var touch_button:Button
var touch_mouse_until:=0

func _ready() -> void:
	game=get_parent()
	inspection=not night_intermission and game.has_method("is_open_world_run") and game.is_open_world_run()
	layer=10
	process_mode=Node.PROCESS_MODE_ALWAYS
	if not night_intermission:
		build_booth()
	var layout:=Control.new()
	layout.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layout)
	action=Button.new()
	action.text="OPEN UPGRADE SHOP"
	action.add_theme_font_size_override("font_size",24)
	action.anchor_left=0.5
	action.anchor_right=0.5
	action.anchor_top=1.0
	action.anchor_bottom=1.0
	action.offset_left=-202
	action.offset_right=202
	action.offset_top=-128
	action.offset_bottom=-67
	layout.add_child(action)
	action.pressed.connect(open_shop)
	action.hide()
	if night_intermission:
		action.text="UPGRADES"
		action.offset_left=-192
		action.offset_right=-8
		action.offset_top=-116
		action.offset_bottom=-60
		continue_button=Button.new()
		continue_button.text="CONTINUE"
		continue_button.add_theme_font_size_override("font_size",24)
		continue_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		continue_button.offset_left=8
		continue_button.offset_right=192
		continue_button.offset_top=-116
		continue_button.offset_bottom=-60
		layout.add_child(continue_button)
		continue_button.pressed.connect(continue_wave)
		continue_button.hide()
	menu=ColorRect.new()
	menu.color=Color(0.04,0.06,0.12,0.82)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_child(menu)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",outline(Color("#202f47"),Color("#f1be67"),22))
	center.add_child(panel)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",11)
	panel.add_child(stack)
	var title:=Label.new()
	title.text="UPGRADE SHOP"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",33)
	title.add_theme_color_override("font_color",Color("#ffdc8c"))
	stack.add_child(title)
	balance=Label.new()
	balance.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	balance.add_theme_font_size_override("font_size",23)
	stack.add_child(balance)
	if night_intermission:
		countdown=Label.new()
		countdown.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		countdown.add_theme_font_size_override("font_size",20)
		stack.add_child(countdown)
	var tabs:=HBoxContainer.new()
	tabs.add_theme_constant_override("separation",14)
	stack.add_child(tabs)
	var group:=ButtonGroup.new()
	upgrades_tab=make_tab(tabs,"UPGRADES",group)
	arsenal_tab=make_tab(tabs,"ARSENAL",group)
	upgrades_tab.pressed.connect(show_page.bind("upgrades"))
	arsenal_tab.pressed.connect(show_page.bind("arsenal"))
	if inspection:
		build_inspector(stack)
	else:
		upgrades_page=VBoxContainer.new()
		upgrades_page.add_theme_constant_override("separation",11)
		stack.add_child(upgrades_page)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",14)
		upgrades_page.add_child(row)
		var gear_row:=HBoxContainer.new()
		gear_row.alignment=BoxContainer.ALIGNMENT_CENTER
		gear_row.add_theme_constant_override("separation",14)
		upgrades_page.add_child(gear_row)
		for key in COST:
			make_card(gear_row if key in ["extended_mag","quick_reload","coin_magnet"] else row,key,Color(TINT[key]),225.0)
		arsenal_page=VBoxContainer.new()
		arsenal_page.add_theme_constant_override("separation",11)
		stack.add_child(arsenal_page)
		for i in range(2):
			var arsenal_row:=HBoxContainer.new()
			arsenal_row.add_theme_constant_override("separation",14)
			arsenal_page.add_child(arsenal_row)
			for j in range(2):
				var key:String=ARSENAL_ORDER[i*2+j]
				make_card(arsenal_row,key,Color(ARSENAL_TINT[key]),344.0)
	notice=Label.new()
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size",20)
	stack.add_child(notice)
	var back:=Button.new()
	back_button=back
	back.text="CONTINUE" if night_intermission else "BACK TO THE STREET"
	back.custom_minimum_size.y=49
	back.add_theme_font_size_override("font_size",22)
	stack.add_child(back)
	back.pressed.connect(continue_wave if night_intermission else close_shop)
	show_page("upgrades")
	menu.hide()

func build_inspector(stack:VBoxContainer)->void:
	var content:=HBoxContainer.new()
	content.add_theme_constant_override("separation",22)
	stack.add_child(content)
	upgrades_page=VBoxContainer.new()
	arsenal_page=VBoxContainer.new()
	content.add_child(upgrades_page)
	content.add_child(arsenal_page)
	for key:String in ["minigun","flame","rapid","extended_mag","quick_reload","smg","burst_rifle","heavy_rifle","sniper"]:
		var page:=arsenal_page if Arsenal.CATALOG.has(key) else upgrades_page
		var row:=Button.new()
		row.custom_minimum_size=Vector2(203,40)
		row.alignment=HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode=true
		row.add_theme_font_size_override("font_size",18)
		row.text=offer_title(key)
		page.add_child(row)
		cards[key]=row
		row.pressed.connect(select_offer.bind(key))
	var detail:=VBoxContainer.new()
	detail.custom_minimum_size.x=368
	content.add_child(detail)
	offer_info=Label.new()
	offer_info.add_theme_font_size_override("font_size",20)
	detail.add_child(offer_info)
	preview=Preview.new()
	detail.add_child(preview)
	preview.setup()
	preview_hint=Label.new()
	preview_hint.custom_minimum_size.y=105
	preview_hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	preview_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(preview_hint)
	buy_button=Button.new()
	buy_button.name="BuySelected"
	buy_button.custom_minimum_size.y=46
	buy_button.pressed.connect(_buy_selected)
	detail.add_child(buy_button)

func select_offer(key:String)->void:
	if not inspection or not cards.has(key):return
	selected_offer=key
	for other in cards:cards[other].set_pressed_no_signal(other==key)
	if opened:
		preview.display(game,key)
		notice.text=""
	refresh_offer()

func refresh_offer()->void:
	if not inspection or selected_offer.is_empty():return
	var key:=selected_offer
	var owned:bool=game.upgrades.has(key)
	var price:=offer_cost(key)
	var pack:=preload("res://levels/arsenal_models.gd").is_pack(key)
	preview_hint.visible=not pack
	preview_hint.text="PERK" if passive_offer(key) else "3D preview pending"
	offer_info.text="%s%s\n%s"%[offer_title(key),"   •   OWNED" if owned else "",offer_description(key)]
	buy_button.text=("ACTIVE" if passive_offer(key) else "EQUIP") if owned else "BUY   $%d"%price
	buy_button.disabled=(owned and passive_offer(key)) or (not owned and game.money<price)

func _buy_selected()->void:
	if opened and not buy_button.disabled:choose(selected_offer)

# Paused street gameplay cannot receive these events. Own one native touch so
# Android mouse emulation cannot select and then purchase from the same tap.
func _input(e:InputEvent)->void:
	if not inspection:return
	if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec()<touch_mouse_until:
		get_viewport().set_input_as_handled()
		return
	if not opened:return
	if e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventScreenTouch:return
	get_viewport().set_input_as_handled()
	touch_mouse_until=Time.get_ticks_msec()+350
	if e.pressed:
		if touch_owner>=0:return
		touch_owner=e.index
		touch_button=null
		var choices:Array=[back_button,upgrades_tab,arsenal_tab,buy_button]
		choices.append_array(cards.values())
		for btn:Button in choices:
			if btn.is_visible_in_tree() and not btn.disabled and btn.get_global_rect().has_point(e.position):
				touch_button=btn
				break
	elif e.index==touch_owner:
		var selected:=touch_button
		touch_button=null
		touch_owner=-1
		if not e.canceled and is_instance_valid(selected) and not selected.disabled and selected.is_visible_in_tree() and selected.get_global_rect().has_point(e.position):
			selected.pressed.emit()

func make_tab(parent:HBoxContainer,text:String,group:ButtonGroup)->Button:
	var tab:=Button.new()
	tab.text=text
	tab.toggle_mode=true
	tab.button_group=group
	tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tab.custom_minimum_size.y=46
	tab.add_theme_font_size_override("font_size",22)
	tab.add_theme_stylebox_override("normal",outline(Color("#16223a"),Color("#476581"),6))
	tab.add_theme_stylebox_override("pressed",outline(Color("#2d4c6b"),Color("#92def7"),6))
	tab.add_theme_stylebox_override("hover_pressed",outline(Color("#365c80"),Color("#c5f4ff"),6))
	tab.add_theme_stylebox_override("focus",outline(Color.TRANSPARENT,Color("#ffd990"),6))
	parent.add_child(tab)
	return tab

func make_card(parent:HBoxContainer,key:String,hue:Color,width:float)->void:
	var b:=Button.new()
	b.custom_minimum_size=Vector2(width,112)
	b.add_theme_font_size_override("font_size",22)
	b.add_theme_color_override("font_color",hue.lightened(0.25))
	b.add_theme_color_override("font_disabled_color",hue.darkened(0.11))
	b.add_theme_stylebox_override("normal",outline(hue.darkened(0.83),hue,10))
	b.add_theme_stylebox_override("hover",outline(hue.darkened(0.70),hue.lightened(0.26),10))
	b.add_theme_stylebox_override("pressed",outline(hue.darkened(0.58),hue.lightened(0.35),10))
	b.add_theme_stylebox_override("disabled",outline(hue.darkened(0.88),hue.darkened(0.40),10))
	b.add_theme_stylebox_override("focus",outline(Color.TRANSPARENT,Color("#ffd990"),6))
	parent.add_child(b)
	cards[key]=b
	b.pressed.connect(choose.bind(key))

func show_page(page:String)->void:
	var show_arsenal:=page=="arsenal"
	current_page="arsenal" if show_arsenal else "upgrades"
	upgrades_page.visible=not show_arsenal
	arsenal_page.visible=show_arsenal
	upgrades_tab.set_pressed_no_signal(not show_arsenal)
	arsenal_tab.set_pressed_no_signal(show_arsenal)
	if inspection:
		select_offer("smg" if show_arsenal else "rapid")
	if opened:
		notice.text="In-game coins only."
		update_cards()

func offer_cost(key:String)->int:
	return int(Arsenal.CATALOG[key].price) if Arsenal.CATALOG.has(key) else int(COST.get(key,-1))

func offer_title(key:String)->String:
	return str(Arsenal.CATALOG[key].title).to_upper() if Arsenal.CATALOG.has(key) else str(TITLE.get(key,""))

func offer_description(key:String)->String:
	return str(Arsenal.CATALOG[key].role) if Arsenal.CATALOG.has(key) else str(DESC.get(key,""))

func outline(fill:Color,edge:Color,pad:int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=edge
	style.set_border_width_all(3)
	style.content_margin_left=pad
	style.content_margin_right=pad
	style.content_margin_top=pad
	style.content_margin_bottom=pad
	return style

func build_booth() -> void:
	var base:=Node3D.new()
	add_child(base)
	base.position=POS
	ReferenceKioskArt.build(game,base,COST)
	# Physical counter, not the sidewalk in front of it.
	game.map_boxes.append(AABB(POS+Vector3(-1.24,0,-0.31),Vector3(2.48,1.09,0.64)))

func offer_is_live()->bool:
	return night_intermission and offered_wave==game.wave and game.wave<3 and game.wave_delay>0.0 and not game.wave_cleared and game.wave_actors.is_empty() and game.wave_queue.is_empty() and not game.changing_map and not game.resetting_run and game.health>0

func offer_wave_shop()->void:
	if not night_intermission or offered_wave==game.wave or game.wave>=3:
		return
	offered_wave=game.wave
	sync_intermission()

func sync_intermission()->void:
	if not night_intermission:
		return
	var live:=offer_is_live()
	if not live and opened:
		close_shop()
	var offer:=live and not opened and not get_tree().paused
	action.visible=offer and shopped_wave!=game.wave
	continue_button.visible=offer
	if opened and live:
		var new_countdown:="NEXT WAVE IN %d"%ceili(game.wave_delay)
		if countdown.text!=new_countdown:
			countdown.text=new_countdown
		if balance.text!="COINS: %d"%game.money:
			update_cards()

func _release_button_focus()->void:
	var focus:=get_viewport().gui_get_focus_owner()
	if is_instance_valid(focus) and (menu.is_ancestor_of(focus) or focus==action or focus==continue_button):
		focus.release_focus()

func dismiss_wave_shop()->void:
	if not night_intermission:
		return
	if opened:
		close_shop()
	_release_button_focus()
	offered_wave=-1
	touch_owner=-1
	touch_button=null
	action.hide()
	continue_button.hide()

func continue_wave()->void:
	if not offer_is_live() or get_tree().paused:
		return
	dismiss_wave_shop()
	# Advance on the same original game update path (no second scheduler).
	game.wave_delay=0.000001
	game.reset_controls()

func night_touch(e:InputEvent)->bool:
	if not night_intermission:
		return false
	if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION:
		return opened or Time.get_ticks_msec()<touch_mouse_until
	if e is InputEventScreenDrag:
		return opened or e.index==touch_owner
	if not (e is InputEventScreenTouch):
		return false
	if not e.pressed:
		if e.index!=touch_owner:
			return opened
		var candidate:=touch_button
		touch_mouse_until=Time.get_ticks_msec()+300
		touch_owner=-1
		touch_button=null
		if not e.canceled and is_instance_valid(candidate) and candidate.is_visible_in_tree() and not candidate.disabled and candidate.get_global_rect().has_point(e.position):
			candidate.pressed.emit()
		return true
	if touch_owner>=0:
		return opened
	var choices:Array[Button]=[action,continue_button]
	if opened:
		choices=[back_button,upgrades_tab,arsenal_tab]
		for key in cards:
			choices.append(cards[key] as Button)
	for candidate:Button in choices:
		if candidate.is_visible_in_tree() and candidate.get_global_rect().has_point(e.position):
			touch_owner=e.index
			touch_mouse_until=Time.get_ticks_msec()+300
			touch_button=candidate
			return true
	return opened

func nearby() -> bool:
	return game.player.position.distance_to(POS+Vector3(0,0,1.0))<2.1

func _process(_dt:float) -> void:
	if night_intermission:
		sync_intermission()
	else:
		action.visible=not opened and not get_tree().paused and nearby() and not game.changing_map

func takes_pointer(e:InputEvent) -> bool:
	return (e is InputEventScreenTouch or e is InputEventMouseButton) and action.visible and action.get_global_rect().has_point(e.position)

func open_shop() -> void:
	if opened or get_tree().paused or ((not offer_is_live() or shopped_wave==game.wave) if night_intermission else not nearby()) or game.changing_map:
		return
	opened=true
	game.reset_controls()
	game.pause_panel.hide()
	game.pause_panel.set_process_input(false)
	if night_intermission:
		shopped_wave=game.wave
		game.wave_delay=NIGHT_SHOP_SECONDS
	else:
		get_tree().paused=true
	menu.show()
	if night_intermission:
		sync_intermission()
	show_page("arsenal" if inspection else "upgrades")
	(arsenal_tab if inspection else upgrades_tab).grab_focus()

func close_shop() -> void:
	if not opened:
		return
	opened=false
	if inspection:
		preview.clear_model()
	if inspection or night_intermission:
		_release_button_focus()
		touch_owner=-1
		touch_button=null
	menu.hide()
	game.pause_panel.show()
	game.pause_panel.set_process_input(true)
	game.reset_controls()
	if not night_intermission:
		get_tree().paused=false

func passive_offer(key:String)->bool:
	return key in ["rapid","extended_mag","quick_reload","coin_magnet"]

func choose(key:String) -> bool:
	if (inspection and not cards.has(key)) or not opened or offer_cost(key)<0 or (night_intermission and not offer_is_live()):
		return false
	if game.upgrades.has(key):
		if passive_offer(key):
			return false
		var equipped:bool=game.equip_special(key)
		notice.text=(offer_title(key)+" equipped.") if equipped else "Out of ammo. Find MAX AMMO."
		return equipped
	if not game.buy_upgrade(key):
		return false
	notice.text="Purchased: "+offer_title(key)+"."
	update_cards()
	game.refresh()
	return true

func update_cards() -> void:
	balance.text="COINS: %d" % game.money
	if inspection:
		refresh_offer()
		return
	for key in cards:
		var b:Button=cards[key]
		var owned:bool=game.upgrades.has(key)
		b.disabled=(owned and passive_offer(key)) or (not owned and game.money<offer_cost(key))
		var foot:String=("ACTIVE" if passive_offer(key) else "EQUIP") if owned else "%d COINS" % offer_cost(key)
		b.text="%s\n%s\n%s" % [offer_title(key),offer_description(key),foot]
