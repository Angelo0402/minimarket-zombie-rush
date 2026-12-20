extends Node3D
## A separate local lobby preview. No fake remote peers or implicit transport.
const Session=preload("res://coop/coop_session.gd")
const Loopback=preload("res://coop/developer_loopback_lobby.gd")
const DeveloperD1Barrier=preload("res://coop/developer_d1_barrier.gd")
const LookProfile=preload("res://wardrobe/lobby_look_profile.gd")
const PreviewHero=preload("res://menu/multiplayer_preview_hero.gd")
const LobbyArt=preload("res://menu/multiplayer_lobby_art.gd")
const LOCAL_PEER:=1
const NAMES:=["Courier","Mechanic","Outrider","Medic"]
const THEMES:=["Night","Teal","Sunset","Slate","Ivory"]
const TITLE:="res://menu/title.tscn"

var session:RefCounted
var loopback:Node
var map_barrier:CanvasLayer
var closing_lobby:=false
var mode_label:Label
var lobby_cam:Camera3D
var stage_seats:Array[Node3D]=[]
var remote_avatars:Dictionary={}
var title_button:Button
var find_button:Button
var ready_button:Button
var character_picker:OptionButton
var preset_picker:OptionButton
var status:Label
var timer:Label
var slots:Array[Label]=[]
var preview:Node3D
var preview_hero:Node3D
var drag_owner:=-1 # touch index; -2 desktop mouse; -1 unused
var overlay:Control

func _ready()->void:
	session=Session.new()
	var stored:=LookProfile.read()
	var result:String=session.join(LOCAL_PEER,String(stored.get("character",Session.CHARACTERS[0])),int(stored.get("preset",0)))
	assert(result.is_empty())
	_build_backdrop()
	_build_overlay()
	var opts:=Loopback.options(OS.get_cmdline_user_args()) if OS.is_debug_build() else {}
	if not opts.is_empty():
		loopback=Loopback.new()
		loopback.name="DeveloperLoopback"
		add_child(loopback)
		loopback.changed.connect(_sync_loopback)
		loopback.map_cancelled.connect(_schedule_back)
		loopback.start(opts)
	else:
		_refresh()


func _build_backdrop()->void:
	var stage:Dictionary=LobbyArt.build(self)
	preview=stage.preview
	stage_seats=stage.seats
	lobby_cam=stage.camera
	_bind_local_preview()

func _bind_local_preview()->void:
	preview_hero=PreviewHero.new()
	preview_hero.scale=Vector3.ONE*1.17
	preview_hero.rotation.y=PI
	preview.add_child(preview_hero)

func _build_overlay()->void:
	var canvas:=CanvasLayer.new()
	canvas.name="LobbyCanvas"
	add_child(canvas)
	overlay=Control.new()
	canvas.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var head:=VBoxContainer.new()
	head.position=Vector2(48,30)
	head.add_theme_constant_override("separation",6)
	overlay.add_child(head)
	var heading:=_text(head,"LobbyTitle","MULTIPLAYER",41)
	heading.add_theme_color_override("font_color",Color("#ffe3a9"))
	mode_label=_text(head,"PreviewMode","LOCAL LOBBY PREVIEW",19)
	status=_text(head,"MatchmakingStatus","Public matchmaking unavailable. No online service is connected.",18)
	timer=_text(head,"LobbyTimer","",18)

	var lower:=VBoxContainer.new()
	lower.name="LobbyControls"
	overlay.add_child(lower)
	lower.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lower.offset_left=-570
	lower.offset_right=570
	lower.offset_top=-142
	lower.offset_bottom=-24
	lower.add_theme_constant_override("separation",10)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	lower.add_child(row)
	for i in Session.MAX_SEATS:
		var seat:=PanelContainer.new()
		var backing:=StyleBoxFlat.new()
		backing.bg_color=Color("#121a28ef") if i==0 else Color("#18202bdd")
		backing.border_color=Color("#cb9861") if i==0 else Color("#637583")
		backing.set_border_width_all(1)
		backing.content_margin_left=13
		backing.content_margin_right=13
		backing.content_margin_top=8
		backing.content_margin_bottom=8
		seat.add_theme_stylebox_override("panel",backing)
		seat.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(seat)
		slots.append(_text(seat,"Seat%d"%i,"",17))

	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	lower.add_child(actions)
	title_button=_button(actions,"BackButton","BACK")
	title_button.pressed.connect(_go_back)
	character_picker=_picker(actions,"CharacterPicker",NAMES)
	character_picker.item_selected.connect(_change_character)
	preset_picker=_picker(actions,"PresetPicker",THEMES)
	preset_picker.item_selected.connect(_change_preset)
	ready_button=_button(actions,"ReadyButton","READY")
	ready_button.pressed.connect(_toggle_ready)
	find_button=_button(actions,"FindMatchButton","FIND MATCH  ·  OFFLINE")
	find_button.disabled=true
	find_button.tooltip_text="Public matchmaking is not available in this build."
	ready_button.grab_focus()

func _text(parent:Control,key:String,value:String,pt:int)->Label:
	var label:=Label.new()
	label.name=key
	label.text=value
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",Color("#e6ebf4"))
	label.add_theme_color_override("font_shadow_color",Color("#10151b"))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",2)
	parent.add_child(label)
	return label

func _button(parent:Control,key:String,title:String)->Button:
	var button:=Button.new()
	button.name=key
	button.text=title
	button.custom_minimum_size.y=55
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",21)
	parent.add_child(button)
	return button

func _picker(parent:Control,key:String,choices:Array)->OptionButton:
	var picker:=OptionButton.new()
	picker.name=key
	picker.custom_minimum_size.y=55
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picker.add_theme_font_size_override("font_size",21)
	for choice:String in choices:
		picker.add_item(choice)
	parent.add_child(picker)
	return picker

func _change_character(index:int)->void:
	if index>=0 and index<Session.CHARACTERS.size():
		var seat:Dictionary=_local_seat()
		if seat.is_empty():
			return
		if is_instance_valid(loopback):
			loopback.request_look(Session.CHARACTERS[index],int(seat.preset))
			_refresh()
			return
		if session.set_look(LOCAL_PEER,Session.CHARACTERS[index],int(seat.preset)).is_empty():
			_store_look()
	_refresh()

func _change_preset(index:int)->void:
	var seat:Dictionary=_local_seat()
	if seat.is_empty():
		return
	if is_instance_valid(loopback):
		loopback.request_look(String(seat.character),index)
		_refresh()
		return
	if session.set_look(LOCAL_PEER,String(seat.character),index).is_empty():
		_store_look()
	_refresh()

func _store_look()->void:
	var seat:Dictionary=session.seat_of(LOCAL_PEER)
	if LookProfile.save(String(seat.character),int(seat.preset))!=OK:
		status.text="Public matchmaking unavailable. This look could not be saved."

func _toggle_ready()->void:
	var seat:Dictionary=_local_seat()
	if seat.is_empty():
		return
	if is_instance_valid(loopback):
		loopback.send_ready(not bool(seat.ready))
		return
	session.set_ready(LOCAL_PEER,not bool(seat.ready))
	_refresh()

func _local_id()->int:
	return int(loopback.local_id) if is_instance_valid(loopback) else LOCAL_PEER

func _local_seat()->Dictionary:
	return session.seat_of(_local_id()) if session!=null else {}

func _sync_loopback()->void:
	session=loopback.session
	_refresh()
	if loopback.load_d1 and loopback.load_epoch>0 and session.phase in ["loading","prep"]:
		if is_instance_valid(map_barrier):
			_sync_dev_map()
		else:
			_sync_dev_map.call_deferred()

func _sync_dev_map()->void:
	if closing_lobby or not is_instance_valid(loopback) or not loopback.confirmed or not session.phase in ["loading","prep"]:
		return
	var seat:=_local_seat()
	if seat.is_empty():
		return
	if not is_instance_valid(map_barrier):
		map_barrier=DeveloperD1Barrier.new()
		add_child(map_barrier)
		map_barrier.local_map_ready.connect(_developer_map_ready)
		map_barrier.load_failed.connect(loopback.abort_local_map)
		map_barrier.cancel_requested.connect(_go_back)
		map_barrier.setup(int(loopback.load_epoch),String(seat.character),int(seat.preset))
		overlay.hide()
		var lobby_art:=get_node_or_null("NeonStreetLobbyArt") as Node3D
		if lobby_art!=null:
			lobby_art.hide()
		for seat_anchor in stage_seats:
			seat_anchor.hide()
	var loaded:=0
	for entry:Dictionary in session.seats:
		if bool(entry.loaded):
			loaded+=1
	map_barrier.update_status(loaded,session.present_count(),session.phase=="prep")
	if session.phase=="prep" and loopback.shared_prep_clock:
		map_barrier.apply_prep_clock(loopback.prep_clock_state)
	if session.phase=="prep" and loopback.rehearse_move:
		map_barrier.enable_rehearsal(loopback)
	if session.phase=="prep" and loopback.observe_wave:
		map_barrier.enable_wave_visual(loopback)

func _developer_map_ready(epoch:int)->void:
	if not closing_lobby and is_instance_valid(map_barrier) and map_barrier.initialized:
		loopback.confirm_local_map(epoch)

func _schedule_back()->void:
	_go_back.call_deferred()


func _refresh()->void:
	if is_instance_valid(loopback):
		_refresh_loopback()
		return
	var seat:Dictionary=session.seat_of(LOCAL_PEER)
	var index:int=Session.CHARACTERS.find(String(seat.character))
	var ready:=bool(seat.ready)
	var look:=int(seat.preset)
	slots[0].text="01  LOCAL    %s  ·  %s"%[NAMES[index], "READY" if ready else "NOT READY"]
	for i in range(1,slots.size()):
		slots[i].text="%02d  EMPTY"%[i+1]
	character_picker.select(index)
	preset_picker.select(look)
	character_picker.disabled=ready
	preset_picker.disabled=ready
	ready_button.text="UNREADY" if ready else "READY"
	if is_instance_valid(preview_hero):
		preview_hero.apply_look(index,look)
		if ready:
			drag_owner=-1
			preview_hero.rotation.y=PI
	timer.text="LOBBY TIMER  %ds  ·  WAITING FOR %d PLAYERS"%[int(ceil(session.lobby_left)),Session.MIN_PLAYERS]

func _refresh_loopback()->void:
	mode_label.text="DEVELOPER LOOPBACK  ·  %s"%String(loopback.role).to_upper()
	status.text=String(loopback.status)
	if not String(loopback.error_code).is_empty() and bool(loopback.confirmed):
		status.text+="  Selection declined: %s."%String(loopback.error_code)
	var seats:Array=session.seats
	var exists:Dictionary={}
	for i in slots.size():
		if i>=seats.size():
			slots[i].text="%02d  EMPTY"%[i+1]
			continue
		var seat:Dictionary=seats[i]
		var id:=int(seat.peer)
		var index:int=Session.CHARACTERS.find(String(seat.character))
		var role_text:="LOCAL" if id==_local_id() else "PEER"
		slots[i].text="%02d  %s   %s  ·  %s"%[i+1,role_text,NAMES[index],"READY" if bool(seat.ready) else "NOT READY"]
		if id==_local_id():
			preview=stage_seats[i]
			if preview_hero.get_parent()!=preview:
				preview_hero.reparent(preview,false)
		else:
			exists[id]=true
			var remote:=remote_avatars.get(id) as Node3D
			if remote==null:
				remote=PreviewHero.new()
				remote.scale=Vector3.ONE*1.17
				remote.rotation.y=PI
				stage_seats[i].add_child(remote)
				remote.name="ConfirmedPeerPreview"
				remote_avatars[id]=remote
			elif remote.get_parent()!=stage_seats[i]:
				remote.reparent(stage_seats[i],false)
			if int(remote.variant)!=index or int(remote.look)!=int(seat.preset):
				remote.apply_look(index,int(seat.preset))
	for id in remote_avatars.keys():
		if not exists.has(id):
			var remote:Node3D=remote_avatars[id]
			remote.hide()
			remote.queue_free()
			remote_avatars.erase(id)
	var local:=_local_seat()
	var available:bool=not local.is_empty() and session.phase=="lobby"
	var ready:=not local.is_empty() and bool(local.ready)
	preview_hero.visible=not local.is_empty()
	character_picker.disabled=not available or ready
	preset_picker.disabled=not available or ready
	ready_button.disabled=not available
	ready_button.text="UNREADY" if ready and available else "READY"
	if not local.is_empty():
		var index:int=Session.CHARACTERS.find(String(local.character))
		var preset:=int(local.preset)
		character_picker.select(index)
		preset_picker.select(preset)
		if int(preview_hero.variant)!=index or int(preview_hero.look)!=preset:
			preview_hero.apply_look(index,preset)
		if ready:
			drag_owner=-1
			preview_hero.rotation.y=PI
	if session.phase=="loading":
		timer.text="HANDSHAKE VERIFIED  ·  NO GAMEPLAY"
	elif bool(loopback.confirmed):
		timer.text="LOBBY TIMER  %ds  ·  %d CONNECTED"%[int(ceil(session.lobby_left)),seats.size()]
	else:
		timer.text="NO CONFIRMED LOCAL SEAT"

func _go_back()->void:
	if closing_lobby:
		return
	closing_lobby=true
	if is_instance_valid(map_barrier):
		map_barrier.shutdown()
	if is_instance_valid(loopback):
		loopback.stop()
	get_tree().change_scene_to_file(TITLE)

func _on_preview_area(point:Vector2)->bool:
	var size:=get_viewport().get_visible_rect().size
	if is_instance_valid(loopback) and is_instance_valid(lobby_cam):
		var anchor:=lobby_cam.unproject_position(preview.global_position+Vector3.UP*1.17)
		return Rect2(anchor-size*Vector2(.085,.20),size*Vector2(.17,.40)).has_point(point)
	return Rect2(size*Vector2(0.12,0.24),size*Vector2(0.29,0.48)).has_point(point)

func _drag_preview(pixels:float)->void:
	preview_hero.rotation.y=wrapf(preview_hero.rotation.y-pixels*0.010,-PI,PI)

func _unhandled_input(event:InputEvent)->void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
		return
	if character_picker.disabled or not is_instance_valid(preview_hero):
		return
	if event is InputEventScreenTouch:
		if event.pressed and drag_owner==-1 and _on_preview_area(event.position):
			drag_owner=event.index
			get_viewport().set_input_as_handled()
		elif not event.pressed and drag_owner==event.index:
			drag_owner=-1
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and drag_owner==event.index:
		_drag_preview(event.relative.x)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and drag_owner==-1 and _on_preview_area(event.position):
			drag_owner=-2
			get_viewport().set_input_as_handled()
		elif not event.pressed and drag_owner==-2:
			drag_owner=-1
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and drag_owner==-2:
		if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
			drag_owner=-1
		else:
			_drag_preview(event.relative.x)
		get_viewport().set_input_as_handled()
