extends "res://coop/window_barricade.gd"
## One solo D1 window. The lobby and co-op map keep their separate authority.
const CENTER := Vector3(-3.9, 0.0, 9.03)
const START := Vector3(-3.9, 0.0, 11.10)
const OUTSIDE := Vector3(-3.9, 0.0, 9.68)
const INSIDE := Vector3(-3.9, 0.0, 8.22)
const BOARD_HIT := 0.65
const CLIMB_TIME := 0.82
const BOARD_BLOCK := AABB(Vector3(-4.86, 0.30, 8.89), Vector3(1.92, 2.10, 0.28))
const Motion := preload("res://zombie_motion.gd")
const Cover := preload("res://levels/enemy_cover_navigation.gd")

var game: Node3D
var actor: Node3D
var routed_wave := -1
var phase := 0
var age := 0.0
var beat := 0.0
var repair_button: Button
var repair_sequence := false
var repair_tween:Tween
var pending_board:=-1

var center_site:=CENTER
var start_site:=START
var outside_site:=OUTSIDE
var inside_site:=INSIDE
var board_block:=BOARD_BLOCK
var service_room:=false

func setup(g: Node3D,offset_x:float=0.0,is_service_room:bool=false) -> void:
	var offset:=Vector3.RIGHT*offset_x
	center_site=CENTER+offset
	start_site=START+offset
	outside_site=OUTSIDE+offset
	inside_site=INSIDE+offset
	board_block=AABB(BOARD_BLOCK.position+offset,BOARD_BLOCK.size)
	service_room=is_service_room
	game = g
	name = "D1ServiceBoardedEntry" if service_room else "D1BoardedEntry"
	position = center_site
	g.add_child(self)
	board_nailed.connect(_grant_cash)
	board_torn.connect(_sync_block)
	_sync_block()
	var overlay := CanvasLayer.new()
	overlay.layer = 5
	add_child(overlay)
	repair_button = Button.new()
	repair_button.text = "REPAIR"
	overlay.add_child(repair_button)
	repair_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	repair_button.offset_left = -62
	repair_button.offset_right = 62
	repair_button.offset_top = -138
	repair_button.offset_bottom = -88
	repair_button.focus_mode = Control.FOCUS_NONE
	repair_button.pressed.connect(try_repair)
	repair_button.hide()

func _process(_dt: float) -> void:
	if is_instance_valid(actor) and not game.wave_actors.has(actor):
		release_route()
	if not is_instance_valid(actor) and crossing:
		release_route()
	repair_button.visible = in_range() and boards < MAX_BOARDS and not crossing
	repair_button.disabled = busy or repair_sequence
	if repair_sequence:
		if crossing or not in_range() or boards >= MAX_BOARDS:
			_cancel_sequence()
		elif not busy and not repair(1):
			_cancel_sequence()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and repair_sequence:
		_cancel_sequence()

func _cancel_sequence() -> void:
	repair_sequence = false
	release_lease(1)
	if repair_tween and repair_tween.is_valid():
		repair_tween.kill()
	repair_tween=null
	if pending_board>=0:
		_sync_board(pending_board)
		if hammer_player: hammer_player.stop()
	pending_board=-1
	busy=false

## Same four authored strikes and payout as co-op; solo can cancel its tween.
func repair(peer:int)->bool:
	if busy or not try_acquire(peer): return false
	busy=true; _build()
	var i:=boards; var board:=board_nodes[i]
	pending_board=i
	board.visible=true; board.position=Vector3(0,0.04,0.65); board.rotation=Vector3(-PI*0.5,0,0)
	for n in nail_nodes[i]: n.visible=false; n.position.z=0.20
	var tilt:=0.03 if i%2==0 else -0.03
	var t:=create_tween().bind_node(self)
	repair_tween=t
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
		pending_board=-1
		repair_tween=null
		if r.ok:
			cash_cue_count+=1
			if cash_player: cash_player.play()
			board_nailed.emit(peer)
		else:
			_sync_board(i))
	return true

func set_crossing(value: bool) -> void:
	if value and repair_sequence:
		_cancel_sequence()
	super.set_crossing(value)

func commit(peer: int) -> Dictionary:
	if peer == 1 and (not repair_sequence or not in_range() or crossing):
		_cancel_sequence()
		return {"ok":false,"reason":"cancelled"}
	return super.commit(peer)

func coop_apply_boards(n:int) -> void:
	n=clampi(n,0,MAX_BOARDS)
	while boards<n:
		boards+=1; revision+=1; _build(); _sync_board(boards-1)
	while boards>n:
		boards-=1; revision+=1; _build(); _sync_board(boards)
	_sync_block()
func in_range() -> bool:
	return game.health > 0 and is_instance_valid(game.player) and not game.intro_playing and not game.changing_map and not game.resetting_run and not game.day_chapter_active and not get_tree().paused and game.player.position.z < center_site.z and game.player.position.distance_to(center_site) < 1.85

func try_repair() -> bool:
	if game.has_method("coop_is_guest") and game.coop_is_guest():
		if in_range() and boards<MAX_BOARDS: game.coop_request("window:"+name)
		return true
	if repair_sequence or crossing or not in_range() or not repair(1):
		return false
	repair_sequence = true
	return true

func pointer_blocks(point: Vector2) -> bool:
	return is_instance_valid(repair_button) and repair_button.visible and repair_button.get_global_rect().has_point(point)

func _grant_cash(peer: int) -> void:
	_sync_block()
	if peer != 1 and game.has_signal("coop_credit"):
		game.coop_credit.emit(peer,REPAIR_PAY,"board:"+name)
	elif peer == 1:
		game.money += REPAIR_PAY
		if is_instance_valid(game.combat_feedback_hud):
			game.combat_feedback_hud.show_cash_popup(center_site + Vector3.UP * 1.35, REPAIR_PAY)

func _sync_block() -> void:
	game.map_boxes.erase(board_block)
	if boards > 0:
		game.map_boxes.append(board_block)

func tear_board() -> bool:
	if boards <= 0:
		return false
	var board := board_nodes[boards-1].duplicate() as Node3D
	add_child(board)
	var y := board.position.y
	if not super.tear_board():
		board.queue_free()
		return false
	# Only the disposable visual copy sheds its fasteners. The authoritative
	# board and its four repair cues stay under the barricade's control.
	var fall := create_tween().set_parallel()
	for n in board.get_children():
		if n is Node3D and n.get_child_count() == 2 and not n is MeshInstance3D:
			var nail := n as Node3D
			var drift := Vector3(signf(nail.position.x)*0.12, -0.24, 0.15)
			fall.tween_property(nail, "position", nail.position + drift, 0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(board, "position", Vector3(0.25, maxf(0.06,y-0.85), -0.48), 0.32)
	fall.tween_property(board, "rotation", Vector3(1.05, 0.22, 0.60), 0.32)
	fall.chain().tween_callback(board.queue_free)
	return true

func can_route(kind: String) -> bool:
	return kind == "walker" and not is_instance_valid(actor) and game.wave != routed_wave and (game.window_spawn_clear(start_site) if service_room else game.horde_site_clear(start_site))

func assign_route(enemy: Node3D) -> void:
	actor = enemy
	routed_wave = game.wave
	phase = 0
	age = 0.0
	beat = 0.0
	enemy.rotation.y = PI

func release_route() -> void:
	if is_instance_valid(actor):
		actor.remove_meta(&"d1_window_crossing")
	set_crossing(false)
	actor = null

func step(enemy: Node3D, dt: float) -> bool:
	if enemy != actor:
		return false
	age += dt
	if not service_room and age > 10.0 and phase == 0 and not crossing and enemy.position.distance_to(outside_site)>0.012:
		release_route()
		return false
	var recoil := move_toward(float(enemy.get_meta("recoil")), 0.0, dt * 2.1)
	enemy.set_meta("recoil", recoil)
	if phase == 0 and enemy.position.distance_to(outside_site) > 0.012:
		var next := enemy.position.move_toward(outside_site, float(enemy.get_meta("speed")) * dt)
		var allowed: Vector3 = next if service_room else game.constrain_move(enemy.position, next)
		if not Cover.first_solid(game, enemy.position, allowed).has_volume():
			enemy.position = allowed
		Motion.animate(enemy, "walker", 0.78, -1.0, recoil, dt)
		return true
	if phase == 0:
		if busy:
			return true
		beat += dt
		if boards > 0:
			Motion.animate(enemy, "walker", 0.0, minf(0.8, beat / BOARD_HIT * 0.8), recoil, dt)
			if beat >= BOARD_HIT:
				tear_board()
				beat = 0.0
			return true
		phase = 1
		beat = 0.0
		enemy.set_meta(&"d1_window_crossing", true)
		set_crossing(true)
	beat += dt
	var t := clampf(beat / CLIMB_TIME, 0.0, 1.0)
	enemy.position = outside_site.lerp(inside_site, smoothstep(0.0, 1.0, t)) + Vector3.UP * (sin(t * PI) * 0.32)
	Motion.animate(enemy, "walker", 0.0, -1.0, recoil, dt)
	pose_window_climb(enemy, t)
	if t >= 1.0:
		enemy.position = inside_site
		release_route()
	return true

## A reach, brace and staggered step over the sill, layered on the existing
## joint drivers only. The existing entry state still owns motion and timing.
static func pose_window_climb(actor:Node3D, t:float)->void:
	var brace := smoothstep(0.0,0.19,t)*(1.0-smoothstep(0.60,0.94,t))
	var lead := smoothstep(0.12,0.42,t)*(1.0-smoothstep(0.52,0.84,t))
	var trail := smoothstep(0.38,0.65,t)*(1.0-smoothstep(0.72,1.0,t))
	var body := actor.get_node("Body") as Node3D
	var left := body.get_node("ArmL") as Node3D
	var right := body.get_node("ArmR") as Node3D
	var leg_l := actor.get_node("LegL") as Node3D
	var leg_r := actor.get_node("LegR") as Node3D
	left.rotation.x = lerpf(left.rotation.x,-1.51,brace)
	right.rotation.x = lerpf(right.rotation.x,-1.25,brace)
	body.rotation.x = lerpf(body.rotation.x,0.30,brace)
	leg_l.rotation.x = lerpf(leg_l.rotation.x,-0.97,lead)
	leg_r.rotation.x = lerpf(leg_r.rotation.x,-0.78,trail)
