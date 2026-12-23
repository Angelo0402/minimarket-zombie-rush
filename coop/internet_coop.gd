extends Node3D
## Internet co-op PRUEBA: Cloudflare Find Match queue + private room code.
## Relay only carries JSON; host phone is authority for zombies/money/revive.
## Separate lobby scene entry, same Operator GLB in lobby/game, one HUD.
const Chars := preload("res://characters/angelo/angelo_characters.gd")
const Authority := preload("res://coop/authority.gd")
const RELAY := "wss://minimarket-coop-relay-prueba.angelo2231994.workers.dev"
const BOUNDS := Rect2(-7.4,-5.4,14.8,10.8)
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
var auto := false
var out_path := ""
var capture_dir := ""
var elapsed := 0.0
var shots := 0
var kills_seen := 0
var revive_seen := false
var status_label: Label
var hud_label: Label
var code_edit: LineEdit
var cam: Camera3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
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

func _build_world() -> void:
	cam = Camera3D.new(); cam.position = Vector3(0,5.2,8.2)
	cam.look_at_from_position(cam.position, Vector3(0,0.8,-0.5)); add_child(cam)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-55,-25,0); moon.light_energy = 0.8; add_child(moon)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.015,0.025,0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55,0.62,0.78)
	e.fog_enabled = true; e.fog_light_color = Color(0.04,0.05,0.09); env.environment = e; add_child(env)
	_box(Vector3(16,0.2,12),Vector3(0,-0.1,0),Color(0.13,0.14,0.17)) # wet tile floor
	_box(Vector3(16,3.4,0.4),Vector3(0,1.7,-6),Color(0.16,0.18,0.22)) # back wall
	_box(Vector3(0.4,3.4,12),Vector3(-8,1.7,0),Color(0.14,0.16,0.2))
	_box(Vector3(0.4,3.4,12),Vector3(8,1.7,0),Color(0.14,0.16,0.2))
	# Detailed minimarket: shelf aisles with product rows, counter, freezer, signs.
	for sx in [-4.8,-1.6,1.6,4.8]:
		_box(Vector3(2.2,1.55,0.55),Vector3(sx,0.78,-2.4),Color(0.2,0.23,0.28))
		for row in 3:
			for i in 7:
				var c = [Color(0.85,0.25,0.18),Color(0.15,0.65,0.75),Color(0.9,0.65,0.15),Color(0.35,0.75,0.3)][(i+row)%4]
				_box(Vector3(0.2,0.32,0.12),Vector3(sx-0.85+i*0.28,0.35+row*0.48,-2.08),c)
	_box(Vector3(4.6,1.05,0.9),Vector3(-4.8,0.53,1.8),Color(0.28,0.2,0.14)) # counter
	_box(Vector3(4.8,0.08,1.0),Vector3(-4.8,1.1,1.8),Color(0.55,0.48,0.38))
	_box(Vector3(0.55,0.4,0.45),Vector3(-6.2,1.35,1.8),Color(0.08,0.1,0.12)) # register
	_box(Vector3(3.6,2.1,0.7),Vector3(5.6,1.05,0.8),Color(0.35,0.65,0.8),0.35) # freezer glass glow
	for i in 5: _box(Vector3(0.5,1.5,0.1),Vector3(4.2+i*0.7,1.0,1.18),Color(0.75,0.9,1.0),0.5)
	_box(Vector3(5.5,0.65,0.12),Vector3(0,2.75,-5.75),Color(0.05,0.75,0.85),1.4) # neon sign bar
	_box(Vector3(2.2,0.5,0.12),Vector3(-5.8,2.5,-5.75),Color(0.95,0.25,0.45),1.1)
	for x in [-6.0,0.0,6.0]:
		var omni := OmniLight3D.new(); omni.position = Vector3(x,3.0,-1.0)
		omni.light_color = Color(0.65,0.8,1.0); omni.omni_range = 8.0; omni.light_energy = 0.7; add_child(omni)
	# Boarded windows / spawn doors at back, routes around aisles stay open.
	for x in [-6.2,-2.1,2.1,6.2]:
		_box(Vector3(1.5,2.1,0.15),Vector3(x,1.05,-5.72),Color(0.05,0.06,0.08))
		for b in 4: _box(Vector3(1.65,0.18,0.08),Vector3(x,0.45+b*0.45,-5.6),Color(0.42,0.28,0.16))

func _box(size:Vector3,pos:Vector3,color:Color,glow:=0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size=size; m.mesh=b; m.position=pos
	var mat := StandardMaterial3D.new(); mat.albedo_color=color
	if glow>0.0: mat.emission_enabled=true; mat.emission=color; mat.emission_energy_multiplier=glow
	m.material_override=mat; add_child(m); return m

func _build_ui() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var panel := VBoxContainer.new(); panel.position=Vector2(24,20); panel.add_theme_constant_override("separation",8); layer.add_child(panel)
	status_label = Label.new(); status_label.add_theme_font_size_override("font_size",24); panel.add_child(status_label)
	hud_label = Label.new(); hud_label.add_theme_font_size_override("font_size",22); panel.add_child(hud_label)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation",8); panel.add_child(row)
	for spec in [["FIND MATCH ONLINE",_find_match],["CREATE CODE",_create_code]]:
		var btn:=Button.new(); btn.text=spec[0]; btn.custom_minimum_size=Vector2(220,52)
		btn.pressed.connect(spec[1]); row.add_child(btn)
	code_edit=LineEdit.new(); code_edit.placeholder_text="CODE"; code_edit.max_length=6
	code_edit.custom_minimum_size=Vector2(130,52); row.add_child(code_edit)
	var join:=Button.new(); join.text="JOIN"; join.custom_minimum_size=Vector2(110,52)
	join.pressed.connect(func(): _join_code(code_edit.text.strip_edges().to_upper())); row.add_child(join)
	var actions:=HBoxContainer.new(); actions.position=Vector2(24,600); actions.add_theme_constant_override("separation",12); layer.add_child(actions)
	var fire:=Button.new(); fire.text="FIRE"; fire.custom_minimum_size=Vector2(150,90)
	fire.button_down.connect(func(): fire_held=true); fire.button_up.connect(func(): fire_held=false); actions.add_child(fire)
	var rev:=Button.new(); rev.text="HOLD REVIVE"; rev.custom_minimum_size=Vector2(190,90)
	rev.button_down.connect(func(): revive_held=true); rev.button_up.connect(func(): revive_held=false); actions.add_child(rev)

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
		cm.radius=0.32; cm.height=1.63; cap.mesh=cm; cap.position.y=0.82; node.add_child(cap)
	node.position=pos; add_child(node)
	players[peer]={"node":node,"pos":pos,"hp":100,"downed":false,"money":500,"look":look,"local":local,"revive":0.0}

func _process(delta:float) -> void:
	elapsed += delta
	if connected:
		ws.poll()
		while ws.get_available_packet_count()>0:
			var parsed=JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(parsed)==TYPE_DICTIONARY: _on_msg(parsed)
		if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and matched:
			status="DISCONNECTED"; matched=false
	_move_local(delta)
	if is_host and matched: _host_sim(delta)
	send_t-=delta
	if matched and send_t<=0.0:
		send_t=0.08
		var me=players.get(my_peer,{})
		if not me.is_empty(): _send({"t":"state","pos":_v(me.pos),"hp":me.hp,"downed":me.downed,"look":me.look})
	if auto: _auto(delta)
	_refresh()

func _move_local(delta:float) -> void:
	var me=players.get(my_peer if my_peer>0 else 1,{})
	if me.is_empty() or bool(me.downed): return
	var input=Vector2.ZERO
	if auto and matched:
		input=Vector2(sin(elapsed*0.9),-0.55).normalized()
	else:
		input=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var pos:Vector3=me.pos
	pos += Vector3(input.x,0,input.y)*3.4*delta
	pos.x=clampf(pos.x,BOUNDS.position.x,BOUNDS.position.x+BOUNDS.size.x)
	pos.z=clampf(pos.z,BOUNDS.position.y,BOUNDS.position.y+BOUNDS.size.y)
	# Shelf/counter collision AABBs, routes around aisles remain open.
	for rect in [Rect2(-6,-2.75,12,0.75),Rect2(-7.1,1.3,4.6,1.0),Rect2(3.8,0.4,3.6,0.85)]:
		if rect.has_point(Vector2(pos.x,pos.z)): pos=me.pos
	me.pos=pos; (me.node as Node3D).position=pos
	if input.length()>0.1:
		(me.node as Node3D).rotation.y=lerp_angle((me.node as Node3D).rotation.y,atan2(input.x,input.y),0.25)
		Chars.play(me.node,"walk_forward")
	else: Chars.play(me.node,"aim_idle" if fire_held else "idle")
	if fire_held or (auto and matched and int(elapsed*2)%2==0):
		if int(elapsed*8)!=int((elapsed-delta)*8): _fire()

func _fire() -> void:
	shots+=1
	if is_host: _host_fire(my_peer)
	else: _send({"t":"fire"})
func _host_fire(peer:int) -> void:
	var p=players.get(peer,{}); if p.is_empty() or bool(p.downed): return
	var best=0; var best_d=999.0
	for id in zombies:
		var d=(zombies[id].pos as Vector3).distance_to(p.pos)
		if d<best_d: best_d=d; best=id
	if best==0 or best_d>9.0: return
	zombies[best].hp=int(zombies[best].hp)-34
	_send({"t":"shot","peer":peer,"zombie":best})
	if int(zombies[best].hp)<=0:
		authority.earn(peer,60,"kill:%d"%best)
		players[peer].money=authority.wallet(peer)+500
		_send({"t":"zombie_died","id":best,"killer":peer,"money":players[peer].money})
		_remove_zombie(best); kills_seen+=1
		if zombies.is_empty():
			wave+=1; _spawn_wave()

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
		if best>0.85:
			z.pos=(z.pos as Vector3).move_toward(target.pos,1.15*delta)
			(z.node as Node3D).position=z.pos
			(z.node as Node3D).look_at(Vector3(target.pos.x,0,target.pos.z),Vector3.UP)
		elif sim_t<=0.0:
			target.hp=maxi(0,int(target.hp)-8)
			if int(target.hp)<=0: target.downed=true
			_send({"t":"hurt","peer":int(z.target),"hp":target.hp,"downed":target.downed})
	# Revive: teammate must hold near downed player; host accumulates.
	for peer in players:
		if not bool(players[peer].downed): continue
		var held=false
		for other in players:
			if other!=peer and not bool(players[other].downed) and bool(players[other].get("revive_held",false)) \
			and (players[other].pos as Vector3).distance_to(players[peer].pos)<=3.2: held=true
		players[peer].revive=float(players[peer].revive)+(delta if held else -delta*0.5)
		if float(players[peer].revive)>=2.0:
			players[peer].downed=false; players[peer].hp=50; players[peer].revive=0.0; revive_seen=true
			_send({"t":"revived","peer":peer,"hp":50})
	if sim_t<=0.0:
		sim_t=0.12
		var arr=[]
		for id in zombies: arr.append({"id":id,"pos":_v(zombies[id].pos),"hp":zombies[id].hp})
		_send({"t":"zombies","wave":wave,"items":arr})

func _spawn_wave() -> void:
	for i in mini(4+wave,10):
		zombie_seq+=1; var id=zombie_seq
		var pos=Vector3(-6.2+float(i%4)*4.1,0,-5.0+float(i/4)*0.7)
		_make_zombie(id,pos,100)
		_send({"t":"zombie_spawn","id":id,"pos":_v(pos),"hp":100})
	_send({"t":"wave","wave":wave})
func _make_zombie(id:int,pos:Vector3,hp:int) -> void:
	if zombies.has(id): return
	var node=Node3D.new(); var cap=MeshInstance3D.new(); var cm=CapsuleMesh.new()
	cm.radius=0.34; cm.height=1.63; cap.mesh=cm; cap.position.y=0.82
	var mat=StandardMaterial3D.new(); mat.albedo_color=Color(0.32,0.55,0.28)
	mat.emission_enabled=true; mat.emission=Color(0.15,0.5,0.18); mat.emission_energy_multiplier=0.45
	cap.material_override=mat; node.add_child(cap)
	var eye=MeshInstance3D.new(); var sm=SphereMesh.new(); sm.radius=0.09; sm.height=0.18
	eye.mesh=sm; eye.position=Vector3(0,1.45,0.3)
	var em=StandardMaterial3D.new(); em.albedo_color=Color(1,0.2,0.1); em.emission_enabled=true; em.emission=Color(1,0.1,0.05); em.emission_energy_multiplier=2.0
	eye.material_override=em; node.add_child(eye)
	node.position=pos; add_child(node)
	zombies[id]={"node":node,"pos":pos,"hp":hp,"target":0}
func _remove_zombie(id:int) -> void:
	if zombies.has(id): (zombies[id].node as Node).queue_free(); zombies.erase(id)

func _on_msg(m:Dictionary) -> void:
	match String(m.get("t","")):
		"queued": my_peer=int(m.peer); status="In queue... waiting for player"
		"matched":
			my_peer=int(m.peer); is_host=bool(m.host); room=String(m.room); matched=true
			status=("HOST room "+room) if is_host else ("JOINED room "+room)
			# Re-key local avatar from placeholder 1 to relay peer id.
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
			players[peer].pos=pos; (players[peer].node as Node3D).position=pos
			if m.has("hp"): players[peer].hp=int(m.hp)
			if m.has("downed"): players[peer].downed=bool(m.downed)
		"fire": if is_host: _host_fire(int(m.get("from",0)))
		"revive_held":
			var peer=int(m.get("from",0))
			if players.has(peer): players[peer].revive_held=bool(m.held)
		"zombie_spawn": _make_zombie(int(m.id),_from_v(m.pos),int(m.hp))
		"zombies":
			wave=int(m.wave)
			for item in m.items:
				var id=int(item.id)
				if not zombies.has(id): _make_zombie(id,_from_v(item.pos),int(item.hp))
				zombies[id].pos=_from_v(item.pos); zombies[id].hp=int(item.hp)
				(zombies[id].node as Node3D).position=zombies[id].pos
		"zombie_died":
			_remove_zombie(int(m.id)); kills_seen+=1
			if int(m.killer)==my_peer and players.has(my_peer): players[my_peer].money=int(m.money)
		"hurt":
			var peer=int(m.peer)
			if players.has(peer): players[peer].hp=int(m.hp); players[peer].downed=bool(m.downed)
		"revived":
			var peer=int(m.peer); revive_seen=true
			if players.has(peer): players[peer].hp=int(m.hp); players[peer].downed=false
		"wave": wave=int(m.wave)
		"peer_left": status="Player left"
		"error": status="ERROR "+String(m.get("reason",""))
	_refresh()

func _auto(delta:float) -> void:
	# Harness: guest walks to host area, fires, holds revive; host forces a
	# down/revive cycle once so sync proof covers revive, not just movement.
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
	if capture_dir!="" and int(elapsed*3)!=int((elapsed-delta)*3):
		DirAccess.make_dir_recursive_absolute(capture_dir)
		var img=get_viewport().get_texture().get_image()
		img.save_png(capture_dir+"/frame_%03d.png"%int(elapsed*3))
	if elapsed>14.0 and out_path!="":
		var me=players.get(my_peer,{})
		var result={"ok":matched,"host":is_host,"peer":my_peer,"room":room,"players":players.size(),
			"zombies":zombies.size(),"wave":wave,"shots":shots,"kills_seen":kills_seen,
			"revive_seen":revive_seen,"money":int(me.get("money",0)),"hp":int(me.get("hp",0)),
			"downed":bool(me.get("downed",false)),"status":status}
		var f=FileAccess.open(out_path,FileAccess.WRITE); f.store_string(JSON.stringify(result)); f.close()
		print("INTERNET_COOP_RESULT ",JSON.stringify(result)); get_tree().quit(0 if matched and players.size()>=2 else 1)

func _refresh() -> void:
	if status_label==null: return
	status_label.text=status+("  •  ROOM "+room if room!="" else "")
	var me=players.get(my_peer if my_peer>0 else 1,{})
	hud_label.text="Wave %d   HP %d   $%d   Players %d   Zombies %d%s"%[wave,int(me.get("hp",100)),int(me.get("money",500)),players.size(),zombies.size(),"   DOWNED - teammate hold revive" if bool(me.get("downed",false)) else ""]
func _v(p:Vector3)->Array: return [snappedf(p.x,0.01),snappedf(p.y,0.01),snappedf(p.z,0.01)]
func _from_v(a)->Vector3:
	if typeof(a)==TYPE_ARRAY and a.size()>=3: return Vector3(float(a[0]),float(a[1]),float(a[2]))
	return Vector3.ZERO
