extends HBoxContainer

const Profile=preload("res://wardrobe/wardrobe_profile.gd")
const Fit=preload("res://wardrobe/wardrobe_fit.gd")
const MenuStyle=preload("res://menu/menu_style.gd")
const PRESET_PATH := "user://wardrobe_presets.cfg"
const PALETTE:Array[String]=["#242c38","#5c795d","#b36b48","#f1c36e","#537eaf","#cfc1a4"]

signal back_requested
var game:Node3D
var state:Dictionary
var preview:SubViewport
var preview_root:Node3D
var preview_actor:Node3D
var preview_fit:Node
var turn_button:Button
var auto_button:Button
var back_button:Button
var next_button:Button
var prev_button:Button
var mode_line:Label
var choice_line:Label
var color_line:Label
var message:Label
var preset_name:LineEdit
var preset_line:Label
var preset_save:Button
var preset_apply:Button
var preset_prev:Button
var preset_next:Button
var presets := ConfigFile.new()
var preset_ids := PackedStringArray()
var preset_index := 0
var current_slot:=0
var turn_y:=0.38
var slot_buttons:Array[Button]=[]
var swatches:Array[Button]=[]
var sliders:Array[HSlider]=[]
var held_touch:=-1
var held_widget:Control
var suppress_mouse_until:=0
var slider_before:Dictionary={}

func _ready()->void:
	add_theme_constant_override("separation",24)
	custom_minimum_size=Vector2(792,470)
	var left:=VBoxContainer.new()
	left.custom_minimum_size.x=254.0
	left.add_theme_constant_override("separation",9)
	add_child(left)
	add_label(left,"WARDROBE",35,Color("#ffd492"))
	var holder:=SubViewportContainer.new()
	holder.custom_minimum_size=Vector2(254.0,283.0)
	holder.stretch=true
	holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
	holder.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var frame:=PanelContainer.new()
	MenuStyle.style_card(frame)
	frame.add_child(holder)
	left.add_child(frame)
	preview=SubViewport.new()
	preview.own_world_3d=true
	preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	preview.gui_disable_input=true
	holder.add_child(preview)
	preview_root=Node3D.new()
	preview.add_child(preview_root)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("#0d1622")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#e6edf7")
	world.environment.ambient_light_energy=0.79
	preview_root.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-31,-37,0)
	light.light_energy=0.94
	preview_root.add_child(light)
	var rim:=OmniLight3D.new()
	rim.position=Vector3(-1.6,1.9,1.4)
	rim.light_color=Color("#7fd8e8")
	rim.light_energy=1.6
	rim.omni_range=5.0
	preview_root.add_child(rim)
	var fill:=OmniLight3D.new()
	fill.position=Vector3(1.5,1.2,-1.8)
	fill.light_color=Color("#ffcd72")
	fill.light_energy=0.7
	fill.omni_range=5.0
	preview_root.add_child(fill)
	var pedestal:=MeshInstance3D.new()
	var disc:=CylinderMesh.new()
	disc.top_radius=0.58
	disc.bottom_radius=0.66
	disc.height=0.07
	pedestal.mesh=disc
	pedestal.position.y=0.035
	var disc_mat:=StandardMaterial3D.new()
	disc_mat.albedo_color=Color("#16283a")
	disc_mat.metallic=0.35
	disc_mat.roughness=0.4
	pedestal.material_override=disc_mat
	preview_root.add_child(pedestal)
	var ring:=MeshInstance3D.new()
	var torus:=TorusMesh.new()
	torus.inner_radius=0.57
	torus.outer_radius=0.65
	ring.mesh=torus
	ring.position.y=0.075
	var ring_mat:=StandardMaterial3D.new()
	ring_mat.albedo_color=Color("#ffcd72")
	ring_mat.emission_enabled=true
	ring_mat.emission=Color("#ffcd72")
	ring_mat.emission_energy_multiplier=0.8
	ring.material_override=ring_mat
	preview_root.add_child(ring)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.05
	camera.position=Vector3(0,1.15,-4.2)
	preview_root.add_child(camera)
	camera.look_at(Vector3(0,0.88,0))
	camera.current=true
	turn_button=button(left,"TURN PREVIEW",36)
	turn_button.pressed.connect(turn_preview)
	back_button=button(left,"BACK",44)
	back_button.pressed.connect(func(): back_requested.emit())

	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",7)
	add_child(right)
	mode_line=add_label(right,"",22,Color("#99e3db"))
	auto_button=button(right,"RESTORE AUTO OUTFIT",43)
	auto_button.pressed.connect(reset_auto)
	var slots:=HBoxContainer.new()
	slots.add_theme_constant_override("separation",5)
	right.add_child(slots)
	for i:int in range(Profile.SLOTS.size()):
		var slot:=button(slots,Profile.NAMES[i],46)
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slot.toggle_mode=true
		MenuStyle.style_selected_toggle(slot)
		slot.pressed.connect(select_slot.bind(i))
		slot_buttons.append(slot)
	var styles:=HBoxContainer.new()
	styles.add_theme_constant_override("separation",9)
	right.add_child(styles)
	prev_button=button(styles,"<",43)
	prev_button.custom_minimum_size.x=59.0
	prev_button.pressed.connect(step_style.bind(-1))
	choice_line=add_label(styles,"",24,Color("#fcfcf5"))
	choice_line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	choice_line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	next_button=button(styles,">",43)
	next_button.custom_minimum_size.x=59.0
	next_button.pressed.connect(step_style.bind(1))
	color_line=add_label(right,"",19,Color("#e8eff6"))
	var colors:=HBoxContainer.new()
	colors.add_theme_constant_override("separation",7)
	right.add_child(colors)
	for hex:String in PALETTE:
		var swatch:=button(colors,"",38)
		swatch.custom_minimum_size.x=51.0
		swatch.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		swatch.tooltip_text=hex.to_upper()
		_paint_swatch(swatch,Color(hex),false)
		swatch.pressed.connect(apply_swatch.bind(Color(hex)))
		swatches.append(swatch)
	for i:int in range(3):
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",9)
		right.add_child(row)
		var label:=add_label(row,["R","G","B"][i],21,Color(["#ffc2b5","#b3e6b1","#b5d9ff"][i]))
		label.custom_minimum_size.x=25.0
		var slider:=HSlider.new()
		slider.min_value=0
		slider.max_value=255
		slider.step=1
		slider.custom_minimum_size.y=29.0
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		MenuStyle.style_slider(slider,Color(["#ff8a75","#7ed492","#7ab8ff"][i]))
		row.add_child(slider)
		slider.value_changed.connect(custom_channel.bind(i))
		slider.drag_ended.connect(func(changed:bool):
			if changed:
				save_selection()
		)
		sliders.append(slider)
	var select_row := HBoxContainer.new()
	right.add_child(select_row)
	preset_prev=button(select_row,"<",44)
	preset_prev.pressed.connect(step_preset.bind(-1))
	preset_line=add_label(select_row,"No saved outfits",17,Color("#e8eff6"))
	preset_line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preset_line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	preset_line.clip_text=true
	preset_next=button(select_row,">",44)
	preset_next.pressed.connect(step_preset.bind(1))
	preset_apply=button(select_row,"APPLY",44)
	preset_apply.pressed.connect(apply_preset)
	var save_row := HBoxContainer.new()
	right.add_child(save_row)
	preset_name=LineEdit.new()
	preset_name.placeholder_text="New outfit name"
	preset_name.max_length=24
	preset_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	MenuStyle.style_line_edit(preset_name)
	save_row.add_child(preset_name)
	preset_name.text_submitted.connect(func(_value:String): save_preset())
	preset_save=button(save_row,"SAVE CURRENT",44)
	preset_save.pressed.connect(save_preset)
	message=add_label(right,"Mix pieces and colors. No effect on stats.",17,Color("#b5c7d9"))
	message.clip_text=true
	hide()

func _paint_swatch(swatch:Button,hex:Color,selected:bool)->void:
	for tone:String in ["normal","hover","pressed","focus"]:
		var tile:=StyleBoxFlat.new()
		tile.bg_color=hex
		if selected:
			tile.border_color=Color.WHITE # white ring reads on every swatch, incl. gold
			tile.set_border_width_all(4)
		else:
			tile.border_color=Color("#cbd8de") if tone=="normal" else Color.WHITE
			tile.set_border_width_all(2)
		tile.set_corner_radius_all(10)
		tile.shadow_color=Color(0,0,0,0.45)
		tile.shadow_size=4
		tile.shadow_offset=Vector2(0,2)
		swatch.add_theme_stylebox_override(tone,tile)

func button(parent:Container,text_value:String,h:float)->Button:
	var n:=Button.new()
	n.text=text_value
	n.custom_minimum_size.y=h
	n.add_theme_font_size_override("font_size",20)
	MenuStyle.style_button(n)
	parent.add_child(n)
	return n

func add_label(parent:Container,text_value:String,font_size:int,tint:Color)->Label:
	var n:=Label.new()
	n.text=text_value
	n.add_theme_font_size_override("font_size",font_size)
	n.add_theme_color_override("font_color",tint)
	MenuStyle.style_label(n)
	parent.add_child(n)
	return n

func open_wardrobe(g:Node3D)->void:
	game=g
	state=Profile.read()
	presets=ConfigFile.new()
	presets.load(PRESET_PATH)
	preset_ids=presets.get_section_keys("presets") if presets.has_section("presets") else PackedStringArray()
	preset_index=0
	preset_name.clear()
	refresh_presets()
	select_slot(0)
	rebuild_preview()
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	show()
	auto_button.grab_focus()

func dismiss()->void:
	save_selection()
	held_touch=-1
	held_widget=null
	slider_before.clear()
	preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if is_instance_valid(preview_actor):
		preview_actor.queue_free()
	preview_fit=null
	hide()

func selected_key()->String:
	return Profile.SLOTS[current_slot]

func select_slot(index:int)->void:
	current_slot=index
	for i:int in range(slot_buttons.size()):
		slot_buttons[i].set_pressed_no_signal(i==index)
	refresh_labels()

func refresh_labels()->void:
	var key:=selected_key()
	var color:Color=state.colors[key]
	choice_line.text=Profile.OPTIONS[key][int(state.styles[key])]
	color_line.text="Custom color %s" % color.to_html(false).to_upper()
	mode_line.text="CUSTOM  •  YOUR PICKS" if state.manual else "AUTO  •  LOCATION OUTFIT"
	for i:int in range(3):
		sliders[i].set_value_no_signal(round(float(color[i])*255.0))
	for i:int in range(swatches.size()):
		_paint_swatch(swatches[i],Color(PALETTE[i]),
			Color(PALETTE[i]).is_equal_approx(color))
	if not preset_ids.is_empty():
		refresh_presets()

func step_style(by:int)->void:
	var key:=selected_key()
	state.styles[key]=posmod(int(state.styles[key])+by,Profile.OPTIONS[key].size())
	enable_manual(true)

func apply_swatch(c:Color)->void:
	state.colors[selected_key()]=c
	enable_manual(true)

func custom_channel(value:float,channel:int)->void:
	var key:=selected_key()
	var c:Color=state.colors[key]
	if is_equal_approx(float(c[channel]),value/255.0):
		return
	c[channel]=value/255.0
	state.colors[key]=c
	enable_manual(false)
	# Mouse drag saves at the end; keyboard slider steps save immediately.
	if held_touch<0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		save_selection()

func enable_manual(persist:bool)->void:
	var switched:bool=not state.manual
	state.manual=true
	game.player.get_node("WardrobeFit").apply(state)
	if switched or not is_instance_valid(preview_fit):
		rebuild_preview()
	else:
		preview_fit.apply(state)
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	refresh_labels()
	if persist:
		save_selection()

func reset_auto()->void:
	state.manual=false
	game.player.get_node("WardrobeFit").apply(state)
	rebuild_preview()
	refresh_labels()
	save_selection()

func save_selection()->void:
	if state.is_empty():
		return
	var result:=Profile.save(state)
	message.text="Mix pieces and colors. No effect on stats." if result==OK else "Could not save wardrobe on this device."

func rebuild_preview()->void:
	if is_instance_valid(preview_actor):
		preview_actor.hide()
		preview_actor.queue_free()
	preview_fit=null
	var source:Skeleton3D=game.player.get_node("CharacterSkeleton") as Skeleton3D
	preview_actor=Node3D.new()
	preview_actor.position=Vector3(0,0.07,0) # feet on the pedestal disc
	preview_actor.rotation.y=turn_y
	preview_root.add_child(preview_actor)
	# Snapshot real bone-attachment poses without duplicating BoneAttachment3D
	# and invoking its bone setter before a skeleton is in the tree.
	var copy:=Skeleton3D.new()
	copy.name="CharacterSkeleton"
	preview_actor.add_child(copy)
	for visual:Node in source.get_children():
		if not visual is BoneAttachment3D:
			continue
		var mount:=Node3D.new()
		mount.name=visual.name
		copy.add_child(mount)
		mount.transform=source.global_transform.affine_inverse()*visual.global_transform
		for child:Node in visual.get_children():
			if child is Node3D and not child.has_meta("held_item") and not child.has_meta(Fit.OWNED):
				mount.add_child(child.duplicate(0))
	if state.manual:
		preview_fit=Fit.install(preview_actor,true)
		preview_fit.apply(state)
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE

func turn_preview()->void:
	turn_y=wrapf(turn_y+PI*0.5,-PI,PI)
	if is_instance_valid(preview_actor):
		preview_actor.rotation.y=turn_y
		preview.render_target_update_mode=SubViewport.UPDATE_ONCE

func refresh_presets()->void:
	var count := preset_ids.size()
	preset_prev.disabled=count<2
	preset_next.disabled=count<2
	preset_apply.disabled=count==0
	preset_line.text="No saved outfits" if count==0 else "%d/%d  %s" % [preset_index+1,count,preset_ids[preset_index]]
	if count>0 and presets.get_value("presets",preset_ids[preset_index],{})==state:
		preset_line.text+="  [Active]"

func step_preset(by:int)->void:
	if preset_ids.size()<2:
		return
	preset_index=posmod(preset_index+by,preset_ids.size())
	refresh_presets()

func save_preset()->void:
	var label := preset_name.text.strip_edges()
	if not label.is_valid_identifier() and not _valid_preset_name(label):
		message.text="Use letters, numbers, spaces, or dashes."
		return
	if presets.has_section_key("presets",label):
		message.text="Name already used. Choose a new name."
		return
	var snapshot := state.duplicate(true)
	# Auto is a location-driven mode, not a named set of pieces.
	if not state.manual:
		message.text="Customize an outfit before saving it."
		return
	presets.set_value("presets",label,snapshot)
	if presets.save(PRESET_PATH)!=OK:
		presets.erase_section_key("presets",label)
		message.text="Could not save outfit on this device."
		return
	preset_ids.append(label)
	preset_index=preset_ids.size()-1
	preset_name.clear()
	preset_name.release_focus()
	refresh_presets()
	message.text="Outfit saved: %s" % label

func _valid_preset_name(label:String)->bool:
	if label.is_empty():
		return false
	for ch:String in label:
		if not (ch.to_lower()!=ch.to_upper() or ch in "0123456789 -_"):
			return false
	return true

func apply_preset()->void:
	if preset_ids.is_empty():
		return
	var label := preset_ids[preset_index]
	var raw:Variant=presets.get_value("presets",label)
	if not raw is Dictionary or not raw.get("styles") is Dictionary or not raw.get("colors") is Dictionary:
		message.text="This outfit could not be loaded."
		return
	var restored := Profile.defaults()
	for key:String in Profile.SLOTS:
		var style:Variant=raw.styles.get(key)
		var color:Variant=raw.colors.get(key)
		if style is int:
			restored.styles[key]=clampi(style,0,Profile.OPTIONS[key].size()-1)
		if color is Color and is_finite(color.r) and is_finite(color.g) and is_finite(color.b):
			restored.colors[key]=Color(clampf(color.r,0.0,1.0),clampf(color.g,0.0,1.0),clampf(color.b,0.0,1.0))
	state=restored
	enable_manual(true)

func widget_at(p:Vector2)->Control:
	for button_item:Button in [auto_button,back_button,turn_button,prev_button,next_button,preset_save,preset_apply,preset_prev,preset_next]+slot_buttons+swatches:
		if not button_item.disabled and button_item.get_global_rect().has_point(p):
			return button_item
	for slider:HSlider in sliders:
		if slider.get_global_rect().has_point(p):
			return slider
	return null

func slide(slider:HSlider,p:Vector2)->void:
	var area:=slider.get_global_rect()
	slider.value=round(clampf((p.x-area.position.x)/maxf(1.0,area.size.x),0.0,1.0)*255.0)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():
		return
	if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec()<suppress_mouse_until:
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch and held_touch<0 and preset_name.get_global_rect().has_point(e.position):
		suppress_mouse_until=Time.get_ticks_msec()+450
		get_viewport().set_input_as_handled()
		if e.pressed and not e.canceled:
			preset_name.grab_focus()
			preset_name.edit()
		return
	if e is InputEventScreenTouch:
		# This visible modal owns every real touch. Non-owner fingers must
		# not leak into Godot's default Button touch-to-mouse path.
		suppress_mouse_until=Time.get_ticks_msec()+450
		get_viewport().set_input_as_handled()
		if e.pressed and not e.canceled and held_touch<0:
			held_widget=widget_at(e.position)
			if held_widget!=null:
				held_touch=e.index
				if held_widget is HSlider:
					slider_before=state.duplicate(true)
					slide(held_widget,e.position)
		elif e.index==held_touch and (not e.pressed or e.canceled):
			var prior:=held_widget
			held_touch=-1
			held_widget=null
			if is_instance_valid(prior):
				if not e.canceled and prior is Button and prior.get_global_rect().has_point(e.position):
					prior.pressed.emit()
				elif prior is HSlider:
					if e.canceled and not slider_before.is_empty():
						state=slider_before
						slider_before={}
						game.player.get_node("WardrobeFit").apply(state)
						rebuild_preview()
						refresh_labels()
					elif not e.canceled:
						slide(prior,e.position)
						save_selection()
					slider_before={}
	elif e is InputEventScreenDrag:
		suppress_mouse_until=Time.get_ticks_msec()+450
		get_viewport().set_input_as_handled()
		if e.index==held_touch and held_widget is HSlider:
			slide(held_widget,e.position)
