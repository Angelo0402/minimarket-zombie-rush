extends RefCounted
## Fictional combat reload state and native touch owner; no physical simulation.
const PISTOL_SECONDS:=0.86
const RIFLE_SECONDS:=1.12
const QUICK_SCALE:=0.76
var kind:=&""
var duration_left:=0.0
var duration_total:=0.0
var button:Button
var ring:Control
var finger:=-1
var mouse_down:=false
var emulated_until:=0
var sound:AudioStreamPlayer

func build(g:Node3D, ui:Control)->void:
	button=Button.new()
	button.name="ReloadButton"
	button.text="RELOAD"
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_size_override("font_size",12)
	ui.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left=-229
	button.offset_right=-179
	button.offset_top=-190
	button.offset_bottom=-140
	for corner in ["normal","hover","pressed","disabled"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#17273ccd") if corner!="disabled" else Color("#18213180")
		style.border_color=Color("#a5daf7") if corner!="disabled" else Color("#52728ba0")
		style.set_border_width_all(2)
		style.set_corner_radius_all(25)
		button.add_theme_stylebox_override(corner,style)
	ring=Control.new()
	ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(ring)
	ring.draw.connect(func()->void:
		if kind!=&"":
			ring.draw_arc(ring.size*0.5,ring.size.x*0.5-4.0,-PI*0.5,-PI*0.5+TAU*maxf(0.001,phase()),32,Color("#77e8ff"),2.0,true)
	)
	sound=AudioStreamPlayer.new()
	sound.name="ReloadLocalCue"
	sound.volume_db=-19.0
	sound.stream=_cue()
	g.add_child(sound)

func sync(g:Node3D)->void:
	if not is_instance_valid(button):
		return
	button.visible=g.special_weapon.is_empty() and not g.intro_playing and not g.changing_map and not g.resetting_run and g.health>0
	button.disabled=not g.can_begin_reload()
	button.text="…" if kind!=&"" else "RELOAD"
	ring.queue_redraw()

func phase()->float:
	return 0.0 if duration_total<=0.0 else clampf(1.0-duration_left/duration_total,0.0,1.0)

func begin(which:StringName, quick:bool)->void:
	kind=which
	duration_total=(RIFLE_SECONDS if which==&"rifle" else PISTOL_SECONDS)*(QUICK_SCALE if quick else 1.0)
	duration_left=duration_total
	if is_instance_valid(sound):
		sound.pitch_scale=1.0/QUICK_SCALE if quick else 1.0
		sound.play()

func tick(dt:float)->StringName:
	if kind==&"":
		return &""
	duration_left=maxf(0.0,duration_left-dt)
	if duration_left>0.0:
		return &""
	var done:=kind
	kind=&""
	duration_total=0.0
	return done

func cancel()->void:
	kind=&""
	duration_left=0.0
	duration_total=0.0
	if is_instance_valid(sound):
		sound.stop()

func clear_pointer()->void:
	finger=-1
	mouse_down=false

func _over(point:Vector2)->bool:
	return is_instance_valid(button) and button.visible and button.get_global_rect().get_center().distance_to(point)<=button.size.x*0.52

func handle(e:InputEvent,g:Node3D)->bool:
	if e is InputEventKey and e.physical_keycode==KEY_R:
		if e.pressed and not e.echo:
			g.begin_basic_reload()
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.device==InputEvent.DEVICE_ID_EMULATION:
			return Time.get_ticks_msec()<emulated_until
		if not e.pressed and mouse_down:
			mouse_down=false
			if _over(e.position):
				g.begin_basic_reload()
			return true
		if e.pressed and _over(e.position):
			mouse_down=true
			return true
	if e is InputEventScreenDrag and e.index==finger:
		return true
	if not e is InputEventScreenTouch:
		return false
	if not e.pressed and e.index==finger:
		finger=-1
		emulated_until=Time.get_ticks_msec()+280
		if not e.canceled and _over(e.position):
			g.begin_basic_reload()
		return true
	if not e.pressed or e.canceled or not _over(e.position):
		return false
	if e.index==g.touch_id or e.index==g.look_id or e.index==g.shoot_touch:
		return false
	if finger<0:
		finger=e.index
		emulated_until=Time.get_ticks_msec()+280
	return true

static func _cue()->AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=12000
	var b:=PackedByteArray()
	var n:=8800
	b.resize(n*2)
	for i in n:
		var t:=float(i)/12000.0
		var first:=t
		var second:=t-0.42
		var a:=sin(TAU*295.0*first)*exp(-43.0*first)
		var c:=sin(TAU*510.0*second)*exp(-58.0*maxf(0.0,second)) if second>=0.0 else 0.0
		b.encode_s16(i*2,roundi((a*0.68+c*0.52)*11500.0))
	wav.data=b
	return wav
