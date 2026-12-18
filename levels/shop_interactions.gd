extends Node3D
const RACK:=Vector3(5.09,0,6.02)
const ANCHOR:=Vector3(4.598,1.30,6.40)
const WORDS:="SUNGLASSES"
var game
var carousel:Node3D
var prompt:Control
var point:=Vector2.ZERO
var hit_rect:=Rect2()
var shown:=false
var finger:=-1
var mouse_down:=false

static func install(g)->Node3D:
	var n:=new()
	n.name="ShopInteractions"
	n.process_mode=Node.PROCESS_MODE_ALWAYS
	n.game=g
	g.add_child(n)
	n.build()
	return n

func piece(b:Dictionary,k:String,p:Vector3,s:Vector3,a:=0.0)->void:
	if not b.has(k):
		b[k]=[]
	var spin:=Basis(Vector3.UP,a)
	b[k].append(Transform3D(spin.scaled_local(s),spin*p))

func build()->void:
	carousel=Node3D.new()
	carousel.name="SunglassesCarousel"
	carousel.position=RACK
	add_child(carousel)
	var b:Dictionary={}
	piece(b,"black",Vector3(0,.07,0),Vector3(.81,.14,.81))
	piece(b,"wood",Vector3(0,.22,0),Vector3(.74,.17,.74))
	piece(b,"metal",Vector3(0,.33,0),Vector3(.79,.06,.79))
	piece(b,"wood",Vector3(0,1.27,0),Vector3(.58,1.82,.58))
	piece(b,"metal",Vector3(0,2.18,0),Vector3(.78,.065,.78))
	piece(b,"back",Vector3(0,2.35,0),Vector3(.75,.29,.75))
	piece(b,"metal",Vector3(0,2.52,0),Vector3(.80,.06,.80))
	for face in range(4):
		var a:=float(face)*PI/2
		piece(b,"back",Vector3(0,1.26,.308),Vector3(.56,1.75,.039),a)
		for side:float in [-1.0,1.0]:
			piece(b,"metal",Vector3(side*.306,1.28,.333),Vector3(.042,1.75,.043),a)
		for row in range(8):
			var y:=.51+float(row)*.202
			var shade:=(row+2*face)%4
			var f:String=["chrome","black","tortoise","pink"][shade]
			var l:String=["lens","tint","lens","olive"][shade]
			piece(b,"rail",Vector3(0,y-.059,.331),Vector3(.48,.022,.037),a)
			for side:float in [-1.0,1.0]:
				piece(b,f,Vector3(side*.073,y,.386),Vector3(.126,.069,.020),a)
				piece(b,l,Vector3(side*.073,y+.001,.401),Vector3(.093,.044,.012),a)
				piece(b,f,Vector3(side*.14,y+.004,.355),Vector3(.017,.019,.071),a)
			piece(b,f,Vector3(0,y+.009,.389),Vector3(.041,.017,.024),a)
		var cap:=Label3D.new()
		cap.text="STAY COOL"
		cap.pixel_size=.00365
		cap.font_size=32
		cap.outline_size=2
		cap.modulate=Color("#e9e2c8")
		cap.position=Basis(Vector3.UP,a)*Vector3(0,2.35,.385)
		cap.rotation.y=a
		carousel.add_child(cap)
	var paint:Dictionary={"black":"#211f22","wood":"#58423a","metal":"#99928a","rail":"#757069","back":"#443936","chrome":"#d5bda6","tortoise":"#ac6545","pink":"#be7c9b","lens":"#242b39","tint":"#694f71","olive":"#455341"}
	var box:=BoxMesh.new()
	for k in b:
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=box
		m.instance_count=b[k].size()
		for i in range(m.instance_count):
			m.set_instance_transform(i,b[k][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=m
		node.material_override=game.mat(Color(paint[k]),.63,.08)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		carousel.add_child(node)
	prompt=Control.new()
	prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.draw.connect(draw_prompt)
	prompt.hide()

func blocked()->bool:
	return not is_instance_valid(game.player) or not is_instance_valid(game.camera) or game.health<=0 or game.intro_playing or game.changing_map or game.resetting_run or get_tree().paused or (is_instance_valid(game.upgrade_kiosk) and game.upgrade_kiosk.opened)

func update_prompt()->void:
	shown=false
	if not blocked():
		var p:Vector3=game.player.global_position
		var vec:=ANCHOR-(p+Vector3.UP*1.3)
		var facing:=Basis(Vector3.UP,game.yaw)*Vector3.FORWARD
		var inside:=p.z<float(game.DOOR_Z)-.04 and p.z>-8.9 and absf(p.x)<6.98
		if inside and vec.length()<=2.65 and (vec.length_squared()<.07 or facing.dot(vec.normalized())>=.45) and not game.camera.is_position_behind(ANCHOR):
			var clear:=true
			for wall:AABB in game.map_boxes:
				if wall.intersects_segment(p+Vector3.UP*1.3,ANCHOR)!=null:
					clear=false
					break
			if clear:
				var screen:Vector2=game.camera.unproject_position(ANCHOR)
				var bounds:Vector2=get_viewport().get_visible_rect().size
				if Rect2(Vector2(22,22),bounds-Vector2(44,44)).has_point(screen) and screen.y<bounds.y-185:
					var w:=ThemeDB.fallback_font.get_string_size(WORDS,HORIZONTAL_ALIGNMENT_LEFT,-1,31).x+68
					point=Vector2(clampf(screen.x,21,bounds.x-w-24),clampf(screen.y,70,bounds.y-198))
					hit_rect=Rect2(point-Vector2(10,31),Vector2(w+17,62))
					shown=true
	prompt.visible=shown
	if shown:
		prompt.queue_redraw()

func _process(_dt:float)->void:
	update_prompt()

func draw_prompt()->void:
	if not shown:
		return
	var font:=ThemeDB.fallback_font
	prompt.draw_circle(point+Vector2(21,2),25,Color(0,0,0,.8),true,-1,true)
	prompt.draw_circle(point+Vector2(21,0),22,Color("#fffdf8"),true,-1,true)
	prompt.draw_string(font,point+Vector2(13,9),"Y",HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("#222631"))
	var at:=point+Vector2(55,10)
	prompt.draw_string_outline(font,at,WORDS,HORIZONTAL_ALIGNMENT_LEFT,-1,31,7,Color(.025,.025,.03,.93))
	prompt.draw_string(font,at,WORDS,HORIZONTAL_ALIGNMENT_LEFT,-1,31,Color("#ffffff"))

func interact()->void:
	var actor:Node3D=game.player
	actor.set_meta("shop_reference_sunglasses",not bool(actor.get_meta("shop_reference_sunglasses",false)))
	carousel.rotation.y+=PI/2

func handle(e:InputEvent)->bool:
	if e is InputEventScreenTouch and e.index==finger and (not e.pressed or e.canceled):
		finger=-1
		update_prompt()
		if not e.canceled and shown and hit_rect.has_point(e.position):
			interact()
		return true
	if e is InputEventScreenDrag and e.index==finger:
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and mouse_down:
		mouse_down=false
		update_prompt()
		if shown and hit_rect.has_point(e.position):
			interact()
		return true
	if e is InputEventMouseMotion or e is InputEventScreenDrag or blocked():
		return false
	update_prompt()
	if not shown:
		return false
	if e is InputEventScreenTouch and e.pressed and not e.canceled and hit_rect.has_point(e.position):
		if finger<0:
			finger=e.index
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and hit_rect.has_point(e.position):
		if e.device!=InputEvent.DEVICE_ID_EMULATION and finger<0:
			mouse_down=true
		return true
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode==KEY_Y or e.keycode==KEY_Y):
		interact()
		return true
	if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y:
		interact()
		return true
	return false
