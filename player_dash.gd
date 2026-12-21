extends RefCounted
## Direction is fixed on press; weapon input keeps its existing owner.
const DURATION:=0.18
const RATE:=12.0
const COOLDOWN:=1.35
const SUBSTEP:=0.10
const CLEARANCE:=0.19
const PROBE_HEIGHT:=0.66

var active_left:=0.0
var cooldown_left:=0.0
var direction:=Vector3.ZERO
var button:Button
var gauge:ProgressBar

func build(ui:Control)->void:
	button=Button.new()
	button.name="DashButton"
	button.text="DASH"
	button.focus_mode=Control.FOCUS_NONE
	# Play input is captured before generic move/aim ownership. Disable Godot
	# button dispatch here so touch-emulated mouse never dashes or fires twice.
	button.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_size_override("font_size",18)
	button.modulate.a=0.85
	ui.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left=-372
	button.offset_right=-230
	button.offset_top=-176
	button.offset_bottom=-118
	gauge=ProgressBar.new()
	gauge.name="DashCooldown"
	gauge.show_percentage=false
	gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gauge.max_value=1.0
	button.add_child(gauge)
	gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	gauge.offset_left=9
	gauge.offset_right=-9
	gauge.offset_top=-9
	gauge.offset_bottom=-5
	gauge.modulate=Color("#8fe9f8")
	sync_hud()

func sync_hud()->void:
	if not is_instance_valid(button):
		return
	button.disabled=cooldown_left>0.0
	gauge.value=1.0-cooldown_left/COOLDOWN

func press(e:InputEvent,g:Node3D,movement:Vector3)->bool:
	if e is InputEventKey:
		if e.physical_keycode!=KEY_SHIFT or not e.pressed:
			return false
		if not e.echo:
			start(g,movement)
		return true
	if not is_instance_valid(button) or not button.is_visible_in_tree():
		return false
	if e is InputEventScreenTouch and e.pressed and not e.canceled:
		if e.index==g.touch_id or e.index==g.look_id or e.index==g.shoot_touch:
			return false
	elif e is InputEventMouseButton:
		if e.button_index!=MOUSE_BUTTON_LEFT or not e.pressed:
			return false
	else:
		return false
	if not button.get_global_rect().has_point(e.position):
		return false
	if e.device!=InputEvent.DEVICE_ID_EMULATION:
		start(g,movement)
	return true

func start(g:Node3D,movement:Vector3)->void:
	if active_left>0.0 or cooldown_left>0.0 or g.get_tree().paused or g.changing_map or g.intro_playing or g.resetting_run or g.health<=0:
		return
	direction=movement.normalized() if movement.length_squared()>0.01 else Basis(Vector3.UP,g.yaw)*Vector3.FORWARD
	active_left=DURATION
	cooldown_left=COOLDOWN
	sync_hud()

func cancel()->void:
	# Pausing cancels the burst, but cannot bypass its cooldown on resume.
	active_left=0.0
	direction=Vector3.ZERO

func step(g:Node3D,dt:float)->bool:
	cooldown_left=maxf(0.0,cooldown_left-dt)
	sync_hud()
	if active_left<=0.0:
		return false
	var distance:=minf(maxf(0.0,dt),active_left)*RATE
	active_left=maxf(0.0,active_left-dt)
	while distance>0.0001:
		var stride:=minf(distance,SUBSTEP)
		var origin:Vector3=g.player.position
		var candidate:Vector3=g.constrain_move(origin,origin+direction*stride)
		if candidate.distance_squared_to(origin)<0.000001 or wall_blocks(g,origin,candidate):
			cancel()
			break
		g.player.position=candidate
		distance-=stride
	return true

func wall_blocks(g:Node3D,origin:Vector3,candidate:Vector3)->bool:
	var a:=origin+Vector3.UP*PROBE_HEIGHT
	var b:=candidate+Vector3.UP*PROBE_HEIGHT
	for volume in g.map_boxes:
		var hitbox:AABB=volume
		if a.y<hitbox.position.y or a.y>hitbox.end.y:
			continue
		var padded:=hitbox.grow(CLEARANCE)
		if padded.has_point(a):
			var closest:=a.clamp(hitbox.position,hitbox.end)
			# Dodge away from an edge if ordinary movement had allowed the
			# player closer than the dash's tighter collision margin.
			if not hitbox.has_point(a) and (b-a).dot(a-closest)>=0.0:
				continue
			if hitbox.has_point(a) and (b-a).dot(a-hitbox.get_center())>0.0:
				continue
		if padded.intersects_segment(a,b)!=null:
			return true
	return false
