extends Node3D
## Internet co-op PRUEBA: Cloudflare Find Match queue + private room code.
## Relay only carries JSON; host phone is authority for zombies/money/revive.
## Separate lobby scene entry, same Operator GLB in lobby/game, one HUD.
const Chars := preload("res://characters/angelo/angelo_characters.gd")
const Authority := preload("res://coop/authority.gd")
const RELAY := "wss://minimarket-coop-relay-prueba.angelo2231994.workers.dev"
const BOUNDS := Rect2(-7.4,-5.4,14.8,10.8)
const REVIVE_RANGE := 2.4
const REVIVE_TIME := 2.0
const OBSTACLES := [Rect2(-5.7,-2.7,1.8,0.6),Rect2(-2.5,-2.7,1.8,0.6),Rect2(0.7,-2.7,1.8,0.6),Rect2(3.9,-2.7,1.8,0.6),Rect2(-6.9,1.75,4.2,0.95),Rect2(4.2,1.2,3.2,0.8)]
var ws := WebSocketPeer.new()
var connected := false
var matched := false
var is_host := false
var my_peer := 0
var room := ""
var status := "FIND MATCH online or enter a private code"
var players := {} # peer -> {node,pos,hp,downed,money,look}
var zombies := {} # id -> {node,pos,hp}
var authority = Authority.new("internet-prueba")
var wave := 1
var zombie_seq := 0
var send_t := 0.0
var sim_t := 0.0
var revive_held := false
var fire_held := false
var stick := Vector2.ZERO
var joy_index := -1
var joy_origin := Vector2.ZERO
var auto := false
var out_path := ""
var capture_dir := ""
var elapsed := 0.0
var shots := 0
var kills_seen := 0
var revive_seen := false
var aim_locks := 0
var status_label: Label
var hud_label: Label
var code_edit: LineEdit
var cam: Camera3D
var joy_pad: Control
var rng := RandomNumberGenerator.new()
var skin_mats: Array[StandardMaterial3D] = []
var cloth_mat: StandardMaterial3D
var eye_mat: StandardMaterial3D
var shoe_mat: StandardMaterial3D

func _ready() -> void:
	rng.randomize()
	_build_materials()
	_build_world()
	_build_ui()
	_spawn_player(1, "operator_sand", Vector3(-0.6,0,3.2), true)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--online-queue": auto = true; _find_match()
		elif a.begins_with("--out="): out_path = a.trim_prefix("--out=")
		elif a.begins_with("--capture-dir="): capture_dir = a.trim_prefix("--capture-dir=")
		elif a.begins_with("--room="): auto = true; _join_code(a.trim_prefix("--room="))
		elif a == "--capture-local":
			auto=true; matched=true; is_host=true; my_peer=1; room="PRUEBA"; status="HOST room PRUEBA"
			_spawn_player(2,"operator_black",Vector3(0.6,0,3.2)); _spawn_wave()
	_refresh()

func _build_materials() -> void:
	# Original night-stocker colors. Not a military/helmet character.
	for tint in [Color(0.62,0.72,0.58), Color(0.55,0.62,0.52), Color(0.70,0.66,0.58)]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.72
		mat.emission_enabled = true
		mat.emission = tint.darkened(0.35)
		mat.emission_energy_multiplier = 0.28
		skin_mats.append(mat)
	cloth_mat = StandardMaterial3D.new()
	cloth_mat.albedo_color = Color(0.08,0.16,0.28)
	cloth_mat.roughness = 0.84
	eye_mat = StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0,0.62,0.18)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0,0.45,0.05)
	eye_mat.emission_energy_multiplier = 2.4
	shoe_mat = StandardMaterial3D.new()
	shoe_mat.albedo_color = Color(0.16,0.12,0.1)

func _build_world() -> void:
	cam = Camera3D.new(); cam.current = true; cam.fov = 58.0
	cam.position = Vector3(0.4,1.7,5.6); add_child(cam)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48,-30,0)
	moon.light_color = Color(0.72,0.8,1.0)
	moon.light_energy = 1.15
	moon.shadow_enabled = false
	add_child(moon)
	# Cheap rim so the shoulder read stays separated from shelves. No extra shadow.
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18,150,0)
	rim.light_color = Color(0.35,0.85,1.0)
	rim.light_energy = 0.55
	rim.shadow_enabled = false
	add_child(rim)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02,0.035,0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62,0.68,0.8)
	e.ambient_light_energy = 0.85
	e.fog_enabled = true; e.fog_light_color = Color(0.05,0.07,0.12)
	e.fog_density = 0.02
	env.environment = e; add_child(env)
	_box(Vector3(16,0.2,12),Vector3(0,-0.1,0),Color(0.16,0.17,0.2))
	_box(Vector3(16,3.4,0.4),Vector3(0,1.7,-6),Color(0.18,0.2,0.26))
	_box(Vector3(0.4,3.4,12),Vector3(-8,1.7,0),Color(0.15,0.17,0.22))
	_box(Vector3(0.4,3.4,12),Vector3(8,1.7,0),Color(0.15,0.17,0.22))
	for sx in [-4.8,-1.6,1.6,4.8]:
		_box(Vector3(1.7,1.35,0.42),Vector3(sx,0.68,-2.4),Color(0.22,0.25,0.32))
		for row in 3:
			for i in 6:
				var c = [Color(0.85,0.25,0.18),Color(0.15,0.65,0.75),Color(0.9,0.65,0.15),Color(0.35,0.75,0.3)][(i+row)%4]
				_box(Vector3(0.18,0.28,0.1),Vector3(sx-0.7+i*0.26,0.32+row*0.4,-2.12),c)
	_box(Vector3(4.2,1.0,0.8),Vector3(-4.8,0.5,2.2),Color(0.32,0.22,0.14))
	_box(Vector3(4.4,0.08,0.9),Vector3(-4.8,1.05,2.2),Color(0.58,0.5,0.38))
	_box(Vector3(0.5,0.35,0.4),Vector3(-6.2,1.28,2.2),Color(0.08,0.1,0.12))
	_box(Vector3(3.2,1.9,0.55),Vector3(5.8,0.95,1.6),Color(0.45,0.78,0.92),0.45)
	_box(Vector3(5.2,0.55,0.1),Vector3(0,2.85,-5.78),Color(0.05,0.85,0.95),1.6)
	_box(Vector3(2.0,0.42,0.1),Vector3(-5.6,2.45,-5.78),Color(0.95,0.28,0.48),1.2)
	for x in [-5.5,0.0,5.5]:
		var omni := OmniLight3D.new(); omni.position = Vector3(x,2.7,-0.4)
		omni.light_color = Color(0.75,0.88,1.0); omni.omni_range = 7.5; omni.light_energy = 0.85
		omni.shadow_enabled = false
		add_child(omni)
	for x in [-6.2,-2.1,2.1,6.2]:
		_box(Vector3(1.35,1.9,0.12),Vector3(x,0.95,-5.75),Color(0.05,0.06,0.08))
		for b in 3: _box(Vector3(1.5,0.16,0.08),Vector3(x,0.5+b*0.5,-5.62),Color(0.45,0.3,0.16))

func _box(size:Vector3,pos:Vector3,color:Color,glow:=0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size=size; m.mesh=b; m.position=pos
	var mat := StandardMaterial3D.new(); mat.albedo_color=color
	if glow>0.0: mat.emission_enabled=true; mat.emission=color; mat.emission_energy_multiplier=glow
	m.material_override=mat; add_child(m); return m

func _build_ui() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var panel := VBoxContainer.new(); panel.position=Vector2(24,16); panel.add_theme_constant_override("separation",6); root.add_child(panel)
	status_label = Label.new(); status_label.add_theme_font_size_override("font_size",22); panel.add_child(status_label)
	hud_label = Label.new(); hud_label.add_theme_font_size_override("font_size",20); panel.add_child(hud_label)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation",8); panel.add_child(row)
	for spec in [["FIND MATCH ONLINE",_find_match],["CREATE CODE",_create_code]]:
		var btn:=Button.new(); btn.text=spec[0]; btn.custom_minimum_size=Vector2(210,48)
		btn.pressed.connect(spec[1]); row.add_child(btn)
	code_edit=LineEdit.new(); code_edit.placeholder_text="CODE"; code_edit.max_length=6
	code_edit.custom_minimum_size=Vector2(120,48); row.add_child(code_edit)
	var join:=Button.new(); join.text="JOIN"; join.custom_minimum_size=Vector2(100,48)
	join.pressed.connect(func(): _join_code(code_edit.text.strip_edges().to_upper())); row.add_child(join)
	joy_pad = JoyPad.new(); joy_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_pad.offset_left = 28; joy_pad.offset_top = -250; joy_pad.offset_right = 250; joy_pad.offset_bottom = -28
	joy_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joy_pad)
	var fire:=Button.new(); fire.text="FIRE"; fire.custom_minimum_size=Vector2(128,128)
	fire.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire.offset_left=-168; fire.offset_top=-196; fire.offset_right=-28; fire.offset_bottom=-56
	fire.button_down.connect(func(): fire_held=true); fire.button_up.connect(func(): fire_held=false)
	root.add_child(fire)
	var rev:=Button.new(); rev.text="REVIVE"; rev.custom_minimum_size=Vector2(112,72)
	rev.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rev.offset_left=-300; rev.offset_top=-150; rev.offset_right=-180; rev.offset_bottom=-70
	rev.button_down.connect(func(): revive_held=true); rev.button_up.connect(func(): revive_held=false)
	root.add_child(rev)
	var cross := Label.new(); cross.text = "+"; cross.add_theme_font_size_override("font_size", 28)
	cross.set_anchors_preset(Control.PRESET_CENTER); cross.offset_left=-10; cross.offset_top=-18; cross.offset_right=18; cross.offset_bottom=18
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)

func _input(event: InputEvent) -> void:
	var vp := get_viewport().get_visible_rect().size
	var zone := Rect2(0, vp.y * 0.42, vp.x * 0.46, vp.y * 0.58)
	if event is InputEventScreenTouch:
		if event.pressed and joy_index < 0 and zone.has_point(event.position):
			joy_index = event.index
			joy_origin = event.position
			stick = Vector2.ZERO
		elif event.index == joy_index and not event.pressed:
			joy_index = -1
			stick = Vector2.ZERO
			if joy_pad is JoyPad: (joy_pad as JoyPad).knob = Vector2.ZERO; joy_pad.queue_redraw()
	elif event is InputEventScreenDrag and event.index == joy_index:
		var drag := event as InputEventScreenDrag
		var raw: Vector2 = drag.position - joy_origin
		stick = raw / 78.0
		if stick.length() > 1.0: stick = stick.normalized()
		if joy_pad is JoyPad:
			(joy_pad as JoyPad).knob = stick * 46.0
			joy_pad.queue_redraw()

func _find_match() -> void: _connect(RELAY+"/queue","Finding match online...")
func _create_code() -> void:
	var chars="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; var code=""
	for i in 6: code += chars[rng.randi_range(0,chars.length()-1)]
	_join_code(code)
func _join_code(code:String) -> void:
	if code.length()!=6: status="Enter a 6-character code"; _refresh(); return
	_connect(RELAY+"/room/"+code,"Joining room "+code+"...")
func _connect(url:String,msg:String) -> void:
	ws=WebSocketPeer.new(); status=msg
	var err=ws.connect_to_url(url)
	if err!=OK: status="CONNECT FAILED %d"%err
	else: connected=true
	_refresh()
func _send(d:Dictionary) -> void:
	if connected and ws.get_ready_state()==WebSocketPeer.STATE_OPEN: ws.send_text(JSON.stringify(d))

func _spawn_player(peer:int,look:String,pos:Vector3,local:=false) -> void:
	if players.has(peer): return
	var node:Node3D=Chars.spawn(look)
	if node==null:
		node=Node3D.new(); var cap:=MeshInstance3D.new(); var cm:=CapsuleMesh.new()
		cm.radius=0.28; cm.height=1.63; cap.mesh=cm; cap.position.y=0.82; node.add_child(cap)
	node.position=pos; add_child(node)
	players[peer]={"node":node,"pos":pos,"hp":100,"downed":false,"money":500,"look":look,"local":local,"revive":0.0,"revive_held":false,"yaw":0.0}

func _process(delta:float) -> void:
	elapsed += delta
	if connected:
		ws.poll()
		while ws.get_available_packet_count()>0:
			var parsed=JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(parsed)==TYPE_DICTIONARY: _on_msg(parsed)
		if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and matched:
			status="DISCONNECTED"; matched=false
	_publish_revive_hold()
	_move_local(delta)
	_drive_remotes(delta)
	if is_host and matched: _host_sim(delta)
	_follow_camera()
	send_t-=delta
	if matched and send_t<=0.0:
		send_t=0.08
		var me=players.get(my_peer,{})
		if not me.is_empty():
			_send({"t":"state","pos":_v(me.pos),"yaw":float(me.get("yaw",0.0)),"revive_held":bool(me.revive_held)})
	if auto: _auto(delta)
	_refresh()

func _local_peer() -> int:
	return my_peer if my_peer>0 else 1

func _publish_revive_hold() -> void:
	var me: Dictionary = players.get(_local_peer(), {})
	if me.is_empty(): return
	# Moving or being downed cancels the hold. The button alone is not enough.
	var held := revive_held and stick.length() < 0.22 and Input.get_vector("ui_left","ui_right","ui_up","ui_down").length() < 0.22 and not bool(me.downed)
	me.revive_held = held
	players[_local_peer()] = me

func _move_local(delta:float) -> void:
	var me=players.get(_local_peer(),{})
	if me.is_empty() or bool(me.downed): return
	var input=Vector2.ZERO
	if auto and matched:
		input=Vector2(sin(elapsed*0.7),-0.65).normalized()
	elif stick.length() > 0.08:
		input = Vector2(stick.x, stick.y)
	else:
		input=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var pos:Vector3=me.pos
	pos += Vector3(input.x,0,input.y)*3.4*delta
	pos.x=clampf(pos.x,BOUNDS.position.x,BOUNDS.position.x+BOUNDS.size.x)
	pos.z=clampf(pos.z,BOUNDS.position.y,BOUNDS.position.y+BOUNDS.size.y)
	for rect in OBSTACLES:
		if rect.has_point(Vector2(pos.x,pos.z)): pos=me.pos
	me.pos=pos; (me.node as Node3D).position=pos
	if input.length()>0.1:
		(me.node as Node3D).rotation.y=lerp_angle((me.node as Node3D).rotation.y,atan2(-input.x,-input.y),0.28)
		me.yaw=(me.node as Node3D).rotation.y
		Chars.drive(me.node, 3.4 * input.length(), absf(input.x) > absf(input.y), false, fire_held, false, false, input.x, delta, input.y)
		Chars.apply_step_bob(me.node)
	else:
		Chars.drive(me.node, 0.0, false, false, fire_held, false, false, 0.0, delta)
	if fire_held or (auto and matched and int(elapsed*2)%2==0):
		if int(elapsed*8)!=int((elapsed-delta)*8): _fire()

func _drive_remotes(delta: float) -> void:
	for peer in players:
		if int(peer) == _local_peer():
			continue
		var p: Dictionary = players[peer]
		if not is_instance_valid(p.node):
			continue
		var node: Node3D = p.node
		if bool(p.downed):
			Chars.play(node, "downed_idle", 0.15)
			continue
		var spd := float(p.get("loco_spd", 0.0))
		var axis := float(p.get("loco_axis", 0.0))
		var forward := float(p.get("loco_forward", 1.0))
		var turn_axis := float(p.get("loco_turn", 0.0))
		Chars.drive(node, spd, absf(axis) > 0.02 and spd > 0.35, false, false, false, false, axis, delta, forward, turn_axis if spd < 0.18 else 0.0)
		Chars.apply_step_bob(node)
		p.loco_spd = maxf(0.0, spd - 8.0 * delta)
		p.loco_turn = 0.0
		players[peer] = p

func _follow_camera() -> void:
	var me: Dictionary = players.get(_local_peer(), {})
	if me.is_empty() or cam == null: return
	var node := me.node as Node3D
	var forward := -node.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001: forward = Vector3(0,0,-1)
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var focus := node.global_position + Vector3.UP * 1.35 + forward * 3.2
	var want := node.global_position - forward * 2.55 + right * 0.55 + Vector3.UP * 1.72
	cam.global_position = cam.global_position.lerp(want, 0.18) if elapsed > 0.05 else want
	if focus.distance_squared_to(cam.global_position) > 0.05:
		cam.look_at(focus, Vector3.UP)

func _fire() -> void:
	shots+=1
	if is_host: _host_fire(my_peer)
	else: _send({"t":"fire"})

func _host_fire(peer:int) -> void:
	var p=players.get(peer,{}); if p.is_empty() or bool(p.downed): return
	var yaw := float(p.get("yaw",(p.node as Node3D).rotation.y))
	var facing := Vector3(-sin(yaw),0,-cos(yaw)).normalized()
	var origin: Vector3 = (p.pos as Vector3) + Vector3.UP * 1.2
	var best=0
	var best_t:=14.0
	for id in zombies:
		var chest: Vector3 = (zombies[id].pos as Vector3) + Vector3.UP * 1.1
		var to := chest - origin
		var t := to.dot(facing)
		if t < 0.2 or t > best_t:
			continue
		var closest := origin + facing * t
		if closest.distance_to(chest) > 0.55:
			continue
		if not _los_clear(p.pos, zombies[id].pos):
			continue
		best_t = t
		best = id
	if best==0: return # shot follows facing; no target snap or cone magnet
	zombies[best].hp=int(zombies[best].hp)-34
	_send({"t":"shot","peer":peer,"zombie":best})
	if int(zombies[best].hp)<=0:
		authority.earn(peer,60,"kill:%d"%best)
		players[peer].money=authority.wallet(peer)+500
		_send({"t":"zombie_died","id":best,"killer":peer,"money":players[peer].money})
		_remove_zombie(best); kills_seen+=1
		if zombies.is_empty():
			wave+=1; _spawn_wave()

func _los_clear(a:Vector3,b:Vector3) -> bool:
	for i in range(1,16):
		var q:=a.lerp(b,float(i)/16.0)
		for rect in OBSTACLES:
			if rect.has_point(Vector2(q.x,q.z)): return false
	return true

func _host_sim(delta:float) -> void:
	sim_t-=delta
	if zombies.is_empty() and matched: _spawn_wave()
	for id in zombies.keys():
		var z=zombies[id]; var target={}
		var best=999.0
		for peer in players:
			if bool(players[peer].downed): continue
			var d=(z.pos as Vector3).distance_to(players[peer].pos)
			if d<best: best=d; target=players[peer]; z.target=peer
		if target.is_empty(): continue
		if best>0.9:
			var step := (target.pos as Vector3) - (z.pos as Vector3)
			step.y = 0.0
			if step.length() > 0.05:
				z.pos = (z.pos as Vector3) + step.normalized() * 1.25 * delta
			(z.node as Node3D).position=z.pos
			(z.node as Node3D).look_at(Vector3(target.pos.x,0,target.pos.z),Vector3.UP)
		elif sim_t<=0.0:
			target.hp=maxi(0,int(target.hp)-8)
			if int(target.hp)<=0: target.downed=true; target.revive=0.0
			_send({"t":"hurt","peer":int(z.target),"hp":target.hp,"downed":target.downed})
	for peer in players:
		if not bool(players[peer].downed):
			players[peer].revive = 0.0
			continue
		var held=false
		for other in players:
			if other==peer or bool(players[other].downed): continue
			if not bool(players[other].get("revive_held",false)): continue
			if (players[other].pos as Vector3).distance_to(players[peer].pos)<=REVIVE_RANGE and _los_clear(players[other].pos,players[peer].pos):
				held=true
		var prev := float(players[peer].revive)
		players[peer].revive = clampf(prev + (delta if held else -delta*1.4), 0.0, REVIVE_TIME)
		if float(players[peer].revive)>=REVIVE_TIME:
			players[peer].downed=false; players[peer].hp=50; players[peer].revive=0.0; revive_seen=true
			_send({"t":"revived","peer":peer,"hp":50})
	if sim_t<=0.0:
		sim_t=0.12
		var arr=[]
		for id in zombies: arr.append({"id":id,"pos":_v(zombies[id].pos),"hp":zombies[id].hp})
		var revs=[]
		for peer in players:
			revs.append({"peer":peer,"v":snappedf(float(players[peer].revive),0.05),"downed":bool(players[peer].downed),"hp":int(players[peer].hp)})
		_send({"t":"zombies","wave":wave,"items":arr,"revives":revs})

func _spawn_wave() -> void:
	# Open aisle mouths and side gaps. Never on top of the player or inside a shelf.
	var sites := [Vector3(-3.2,0,-0.4), Vector3(0.0,0,-0.8), Vector3(3.2,0,-0.4), Vector3(-6.4,0,0.2), Vector3(6.4,0,-0.2), Vector3(-3.2,0,-4.2), Vector3(3.2,0,-4.2)]
	for i in mini(4+wave,7):
		zombie_seq+=1; var id=zombie_seq
		var pos: Vector3 = sites[i % sites.size()]
		var best_d := -1.0
		for site in sites:
			var d := 999.0
			for peer in players: d=minf(d,site.distance_to(players[peer].pos))
			if d>best_d: best_d=d; pos=site
		if best_d < 4.0: continue # never spawn on/near a player
		pos.x += float((id % 3) - 1) * 0.25
		_make_zombie(id,pos,100)
		_send({"t":"zombie_spawn","id":id,"pos":_v(pos),"hp":100})
	_send({"t":"wave","wave":wave})

func _make_zombie(id:int,pos:Vector3,hp:int) -> void:
	if zombies.has(id): return
	var node:=Node3D.new()
	var skin: Material = skin_mats[id % skin_mats.size()]
	_part(node, CapsuleMesh.new(), skin, Vector3(0,0.78,0), Vector3(0.34,0.34,0.92))
	var head := SphereMesh.new(); head.radius = 0.26; head.height = 0.52
	_part(node, head, skin, Vector3(0,1.38,0.02), Vector3.ONE)
	var eye := SphereMesh.new(); eye.radius = 0.045; eye.height = 0.09
	_part(node, eye, eye_mat, Vector3(-0.08,1.42,0.2), Vector3.ONE)
	_part(node, eye, eye_mat, Vector3(0.08,1.42,0.2), Vector3.ONE)
	_part(node, BoxMesh.new(), cloth_mat, Vector3(0,0.92,0.02), Vector3(0.46,0.42,0.28))
	_part(node, BoxMesh.new(), shoe_mat, Vector3(-0.1,0.08,0.06), Vector3(0.16,0.1,0.28))
	node.position=pos; add_child(node)
	zombies[id]={"node":node,"pos":pos,"hp":hp,"target":0}

func _part(parent: Node3D, mesh: PrimitiveMesh, mat: Material, pos: Vector3, squash: Vector3) -> void:
	var inst := MeshInstance3D.new()
	if mesh is CapsuleMesh:
		(mesh as CapsuleMesh).radius = 0.28
		(mesh as CapsuleMesh).height = 0.9
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	inst.scale = squash if mesh is BoxMesh or mesh is CapsuleMesh else Vector3.ONE
	if mesh is SphereMesh and pos.y < 1.2:
		inst.scale = squash
	parent.add_child(inst)

func _remove_zombie(id:int) -> void:
	if zombies.has(id): (zombies[id].node as Node).queue_free(); zombies.erase(id)

func _on_msg(m:Dictionary) -> void:
	match String(m.get("t","")):
		"queued": my_peer=int(m.peer); status="In queue... waiting for player"
		"matched":
			my_peer=int(m.peer); is_host=bool(m.host); room=String(m.room); matched=true
			status=("HOST room "+room) if is_host else ("JOINED room "+room)
			if players.has(1) and my_peer!=1:
				players[my_peer]=players[1]; players.erase(1)
			if is_host:
				players[my_peer].money=500; authority.wallets[my_peer]=0
				_spawn_wave()
			_send({"t":"hello","look":"operator_sand","pos":_v(players[my_peer].pos)})
		"hello","state":
			var peer=int(m.get("from",0)); if peer<=0 or peer==my_peer: return
			var pos=_from_v(m.get("pos",[0.6,0,3.2]))
			if not players.has(peer):
				_spawn_player(peer,String(m.get("look","operator_sand")),pos)
				if is_host: authority.wallets[peer]=0
			var remote: Node3D = players[peer].node
			var travel: Vector3 = pos - (players[peer].pos as Vector3)
			players[peer].loco_spd = travel.length() / 0.08
			var local := Basis(Vector3.UP, -remote.rotation.y) * travel
			players[peer].loco_axis = local.x
			players[peer].loco_forward = local.z
			var yaw_before := remote.rotation.y
			players[peer].pos=pos; remote.position=pos
			if m.has("yaw"):
				players[peer].yaw=float(m.yaw); remote.rotation.y=float(m.yaw)
				var yaw_delta := wrapf(remote.rotation.y - yaw_before, -PI, PI)
				players[peer].loco_turn = signf(yaw_delta) if absf(yaw_delta) > 0.08 and travel.length() < 0.02 else 0.0
			if not is_host and m.has("hp"): players[peer].hp=int(m.hp)
			if not is_host and m.has("downed"): players[peer].downed=bool(m.downed)
			if m.has("revive_held"): players[peer].revive_held=bool(m.revive_held)
		"fire": if is_host: _host_fire(int(m.get("from",0)))
		"revive_held":
			var peer=int(m.get("from",0))
			if players.has(peer): players[peer].revive_held=bool(m.held)
		"zombie_spawn": _make_zombie(int(m.id),_from_v(m.pos),int(m.hp))
		"zombies":
			wave=int(m.wave)
			for item in m.get("items",[]):
				var id=int(item.id)
				if not zombies.has(id): _make_zombie(id,_from_v(item.pos),int(item.hp))
				zombies[id].pos=_from_v(item.pos); zombies[id].hp=int(item.hp)
				(zombies[id].node as Node3D).position=zombies[id].pos
			for item in m.get("revives",[]):
				var peer=int(item.peer)
				if players.has(peer) and peer!=my_peer:
					players[peer].revive=float(item.v)
					players[peer].downed=bool(item.downed)
					players[peer].hp=int(item.hp)
				elif players.has(peer) and not is_host:
					players[peer].revive=float(item.v)
					players[peer].downed=bool(item.downed)
					players[peer].hp=int(item.hp)
		"zombie_died":
			_remove_zombie(int(m.id)); kills_seen+=1
			if int(m.killer)==my_peer and players.has(my_peer): players[my_peer].money=int(m.money)
		"hurt":
			var peer=int(m.peer)
			if players.has(peer): players[peer].hp=int(m.hp); players[peer].downed=bool(m.downed)
		"revived":
			var peer=int(m.peer); revive_seen=true
			if players.has(peer): players[peer].hp=int(m.hp); players[peer].downed=false; players[peer].revive=0.0
		"wave": wave=int(m.wave)
		"peer_left":
			status="Player left"
			var left=int(m.get("peer",m.get("from",0)))
			if players.has(left): players[left].revive_held=false
		"error": status="ERROR "+String(m.get("reason",""))
	_refresh()

func _auto(delta:float) -> void:
	if matched and is_host:
		players[my_peer].hp=100; players[my_peer].downed=false
	if matched and is_host and elapsed>4.0 and not revive_seen:
		for peer in players:
			if peer!=my_peer and not bool(players[peer].downed):
				players[peer].hp=0; players[peer].downed=true
				_send({"t":"hurt","peer":peer,"hp":0,"downed":true})
	if matched and is_host:
		revive_held=true
		if players.has(my_peer): players[my_peer].revive_held=true
	if capture_dir!="" and int(elapsed*4)!=int((elapsed-delta)*4):
		DirAccess.make_dir_recursive_absolute(capture_dir)
		var img=get_viewport().get_texture().get_image()
		img.save_png(capture_dir+"/frame_%03d.png"%int(elapsed*4))
	if elapsed>12.0 and out_path!="":
		var me=players.get(my_peer,{})
		var result={"ok":matched,"host":is_host,"peer":my_peer,"room":room,"players":players.size(),
			"zombies":zombies.size(),"wave":wave,"shots":shots,"kills_seen":kills_seen,
			"revive_seen":revive_seen,"aim_locks":aim_locks,"money":int(me.get("money",0)),"hp":int(me.get("hp",0)),
			"downed":bool(me.get("downed",false)),"status":status}
		var f=FileAccess.open(out_path,FileAccess.WRITE); f.store_string(JSON.stringify(result)); f.close()
		print("INTERNET_COOP_RESULT ",JSON.stringify(result)); get_tree().quit(0 if matched and players.size()>=2 else 1)

func _refresh() -> void:
	if status_label==null: return
	status_label.text=status+("  •  ROOM "+room if room!="" else "")
	var me=players.get(_local_peer(),{})
	var revive_txt := ""
	if bool(me.get("downed",false)):
		revive_txt = "   CAIDO — compañero mantiene REVIVE"
	else:
		for peer in players:
			if peer==_local_peer() or not bool(players[peer].get("downed",false)): continue
			var pct := int(round(float(players[peer].get("revive",0.0))/REVIVE_TIME*100.0))
			if pct>0: revive_txt = "   REVIVE %d%%"%pct
	hud_label.text="Wave %d   HP %d   $%d   Players %d   Zombies %d%s"%[wave,int(me.get("hp",100)),int(me.get("money",500)),players.size(),zombies.size(),revive_txt]

func _v(p:Vector3)->Array: return [snappedf(p.x,0.01),snappedf(p.y,0.01),snappedf(p.z,0.01)]
func _from_v(a)->Vector3:
	if typeof(a)==TYPE_ARRAY and a.size()>=3: return Vector3(float(a[0]),float(a[1]),float(a[2]))
	return Vector3.ZERO

class JoyPad extends Control:
	var knob := Vector2.ZERO
	func _draw() -> void:
		var c := Vector2(110, 110)
		draw_circle(c, 96, Color(0.07, 0.09, 0.12, 0.42))
		draw_arc(c, 96, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
		draw_circle(c + knob, 34, Color(0.92, 0.96, 1.0, 0.88))
