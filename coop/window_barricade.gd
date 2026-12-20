extends Node3D
## PRUEBA aislada: ventana de tablas co-op. Host autoritativo en logica pura;
## visual determinista: tabla sube del piso, 4 clavos (2 por extremo), +$10
## solo al completar. Sin fisica por tabla. Dot: arte/perimetro; Muse: logica.
signal nail_hit(index:int)
signal board_nailed(peer:int)
signal board_torn

const MAX_BOARDS:=5
const REPAIR_PAY:=10
const WIDTH:=1.9

var boards:=3
var revision:=0
var lease_peer:=0
var crossing:=false
# SINGLE wallet (bloque7): +$10 lands in the shared match authority.
const Authority:=preload("res://coop/authority.gd")
var authority=Authority.new("coop-barricade-standalone")
var window_id:="" # host sets unique per window; default instance id
var committed:={}
var entry_point:=Vector3(0,0,-3.2) # spawn fuera del mapa, frente a ventana
var board_nodes:Array[Node3D]=[]
var nail_nodes:Array=[]
var busy:=false
var cash_player:AudioStreamPlayer
var hammer_player:AudioStreamPlayer
var cash_cue_count:=0
var nail_cue_count:=0

static func _mat(c:Color,rough:=0.8,glow:=0.0,metal:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=rough; m.metallic=metal
	if glow>0.0: m.emission_enabled=true; m.emission=c; m.emission_energy_multiplier=glow
	return m

func _box(parent:Node3D,pos:Vector3,dim:Vector3,m:Material)->MeshInstance3D:
	var b:=MeshInstance3D.new(); var g:=BoxMesh.new(); g.size=dim
	b.mesh=g; b.material_override=m; b.position=pos
	b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(b); return b

func _ready()->void:
	cash_player=AudioStreamPlayer.new(); cash_player.stream=load("res://audio/cashin_coins.ogg"); add_child(cash_player)
	hammer_player=AudioStreamPlayer.new(); hammer_player.stream=load("res://audio/hammer_nails.wav"); add_child(hammer_player)
	_build()

func _slot_y(i:int)->float: return 0.92+0.32*i

func _build()->void:
	if not board_nodes.is_empty(): return
	var wood:=_mat(Color("#bb7640")); var grain:=_mat(Color("#694630"),0.9)
	var steel:=_mat(Color("#c8ccd4"),0.35,0.08,0.85)
	for i in MAX_BOARDS:
		var board:=Node3D.new(); add_child(board); board_nodes.append(board)
		_box(board,Vector3.ZERO,Vector3(WIDTH,0.28,0.05),wood)
		for j in 3: _box(board,Vector3(0,-0.08+0.08*j,0.028),Vector3(WIDTH*0.92,0.018,0.006),grain)
		var nails:Array[Node3D]=[]
		for p in [Vector2(-1,1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1)]:
			var nail:=Node3D.new()
			nail.position=Vector3(p.x*(WIDTH*0.5-0.14),p.y*0.075,0.038)
			board.add_child(nail); nails.append(nail)
			for part in [[0.016,0.09,-0.045],[0.045,0.02,0.0]]:
				var mi:=MeshInstance3D.new(); var cyl:=CylinderMesh.new()
				cyl.top_radius=part[0]; cyl.bottom_radius=part[0]; cyl.height=part[1]; cyl.radial_segments=8
				mi.mesh=cyl; mi.material_override=steel; mi.rotation.x=PI*0.5; mi.position.z=part[2]
				mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nail.add_child(mi)
		nail_nodes.append(nails)
		_sync_board(i)

func _sync_board(i:int)->void:
	if i<0 or i>=board_nodes.size(): return
	var board:=board_nodes[i]
	if i<boards:
		board.visible=true; board.position=Vector3(0,_slot_y(i),0.06); board.rotation=Vector3(0,0,0.02 if i%2==0 else -0.02)
		for n in nail_nodes[i]: n.visible=true; n.position.z=0.038
	else:
		board.visible=false

func bind_authority(auth)->void: authority=auth

func wallet(peer:int)->int: return authority.wallet(peer)

func try_acquire(peer:int)->bool:
	if crossing or boards>=MAX_BOARDS or lease_peer!=0 or peer<=0: return false
	lease_peer=peer; return true

func release_lease(peer:int)->void:
	if lease_peer==peer: lease_peer=0

func set_crossing(v:bool)->void:
	crossing=v
	if v: lease_peer=0 # zombie en hueco cancela reparacion sin pago

func tear_board()->bool:
	if boards<=0: return false
	boards-=1; revision+=1; _sync_board(boards); board_torn.emit(); return true

## Commit host: una tabla, +$10 una vez. key idempotente anti doble cobro.
func commit(peer:int)->Dictionary:
	var key="%d:%d:%d"%[boards,revision,peer]
	if committed.has(key): return {"ok":false,"reason":"already_committed"}
	if crossing: return {"ok":false,"reason":"crossing"}
	if boards>=MAX_BOARDS: return {"ok":false,"reason":"full"}
	if lease_peer!=peer: return {"ok":false,"reason":"no_lease"}
	# Authority claims board:<window>:<boards>:<revision> once and
	# pays fixed BOARD_PAY into the shared pocket; a second window
	# instance with the same window_id/revision cannot double-pay.
	var wid:=window_id if window_id!="" else str(get_instance_id())
	var claim:="board:%s:%d:%d"%[wid,boards,revision]
	var paid:Dictionary=authority.commit_board(peer,claim,claim)
	if not paid.get("ok",false): return paid
	committed[key]=true; boards+=1; revision+=1; lease_peer=0
	return {"ok":true,"boards":boards,"revision":revision,"peer":peer,"balance":wallet(peer),"pay":int(paid["pay"])}

## Reparacion visual completa: sube del piso, clava 4, cobra al final.
func repair(peer:int)->bool:
	if busy or not try_acquire(peer): return false
	busy=true; _build()
	var i:=boards; var board:=board_nodes[i]
	board.visible=true; board.position=Vector3(0,0.04,0.65); board.rotation=Vector3(-PI*0.5,0,0)
	for n in nail_nodes[i]: n.visible=false; n.position.z=0.20
	var tilt:=0.03 if i%2==0 else -0.03
	var t:=create_tween().bind_node(self)
	t.tween_property(board,"position",Vector3(0,_slot_y(i),0.06),0.50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(board,"rotation",Vector3(0,0,tilt),0.50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(board,"position:z",0.045,0.07)
	t.tween_callback(func()->void:
		if hammer_player: hammer_player.play())
	for k in 4:
		var nail:Node3D=nail_nodes[i][k]
		t.tween_callback(nail.show)
		t.tween_property(nail,"position:z",0.038,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func()->void: nail_cue_count+=1; nail_hit.emit(k))
		t.parallel().tween_property(board,"rotation:z",tilt+(0.01 if k%2==0 else -0.01),0.05)
		t.tween_property(board,"rotation:z",tilt,0.06)
		if k<3: t.tween_interval(0.05)
	t.tween_callback(func()->void:
		var r:=commit(peer); busy=false
		if r.ok:
			cash_cue_count+=1
			if cash_player: cash_player.play()
			board_nailed.emit(peer)
		else:
			_sync_board(i))
	return true
