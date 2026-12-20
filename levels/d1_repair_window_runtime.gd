extends "res://coop/window_barricade.gd"

const CENTER := Vector3(-3.9, 0.0, 9.03)
const START := Vector3(-3.9, 0.0, 11.02)
const OUTSIDE := Vector3(-3.9, 0.0, 9.68)
const INSIDE := Vector3(-3.9, 0.0, 8.20)
const BLOCK := AABB(Vector3(-4.86, 0.02, 8.89), Vector3(1.92, 2.38, 0.28))
const COVER := preload("res://levels/enemy_cover_navigation.gd")
const BOARD_SWING_SECONDS := 0.65
const BREACH_PROGRESS := &"window_breach_progress"
const NORTH_CENTER:=Vector3(6.75,0,73.35)
const NORTH_START:=Vector3(6.75,0,78.15)
const NORTH_OUTSIDE:=Vector3(6.75,0,74.04)
const NORTH_INSIDE:=Vector3(6.75,0,72.38)
const NORTH_BLOCK:=AABB(Vector3(5.79,0.02,73.21),Vector3(1.92,2.38,0.28))

var north_annex:=false
var start_pos:=START
var outside_pos:=OUTSIDE
var inside_pos:=INSIDE
var board_block:=BLOCK


var game:Node3D
var prompt:Button
var routed_wave := -1
var owner_actor:Node3D
var route_age := 0.0
var next_tear := 0.0
var phase := 0

func setup(host:Node3D,is_north_annex:=false) -> void:
	game=host
	north_annex=is_north_annex
	name="NorthRepairWindow" if north_annex else "WorldRepairWindow"
	position=NORTH_CENTER if north_annex else CENTER
	start_pos=NORTH_START if north_annex else START
	outside_pos=NORTH_OUTSIDE if north_annex else OUTSIDE
	inside_pos=NORTH_INSIDE if north_annex else INSIDE
	board_block=NORTH_BLOCK if north_annex else BLOCK
	game.add_child(self)
	board_nailed.connect(_grant)
	board_torn.connect(_refresh_block)
	_refresh_block()

func setup_input() -> void:
	var overlay:=CanvasLayer.new()
	overlay.layer=5
	add_child(overlay)
	prompt=Button.new()
	prompt.text="REPAIR"
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-58
	prompt.offset_right=58
	prompt.offset_top=-140
	prompt.offset_bottom=-92
	prompt.focus_mode=Control.FOCUS_NONE
	prompt.hide()
	prompt.pressed.connect(try_player_repair)

func _process(_dt:float) -> void:
	if is_instance_valid(prompt):
		prompt.visible=in_range() and boards<MAX_BOARDS and not crossing
		prompt.disabled=busy
	if not is_instance_valid(owner_actor) or not game.wave_actors.has(owner_actor):
		if crossing:
			set_crossing(false)
		owner_actor=null

func in_range() -> bool:
	if not is_instance_valid(game.player) or game.changing_map or game.resetting_run or game.intro_playing or game.day_chapter_active or game.player.position.distance_to(position)>=1.85:
		return false
	# North kits are stored on the sheltered side of this loading facade.
	return not north_annex or (game.player.position.z<NORTH_CENTER.z and absf(game.player.position.x-NORTH_CENTER.x)<1.0)

func pointer_blocks(point:Vector2) -> bool:
	return is_instance_valid(prompt) and prompt.visible and prompt.get_global_rect().has_point(point)

func try_player_repair() -> bool:
	return in_range() and repair(1)

func _grant(peer:int) -> void:
	_refresh_block()
	if peer==1:
		game.money+=REPAIR_PAY
		if is_instance_valid(game.combat_feedback_hud):
			game.combat_feedback_hud.show_cash_popup(position+Vector3.UP*1.35, REPAIR_PAY)

func _refresh_block() -> void:
	game.map_boxes.erase(board_block)
	if boards>0:
		game.map_boxes.append(board_block)

func tear_board() -> bool:
	if game.dev_entry_built:
		return super.tear_board()
	if boards<=0:
		return false
	var fragment := board_nodes[boards-1].duplicate() as Node3D
	add_child(fragment)
	var height := fragment.position.y
	var completed := super.tear_board()
	var fall := create_tween().bind_node(fragment).set_parallel()
	fall.tween_property(fragment,"position",Vector3(0.30,maxf(0.06,height-1.0),-0.48),0.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(fragment,"rotation",Vector3(1.15,0.22,0.74),0.33)
	fall.chain().tween_callback(fragment.queue_free)
	return completed

# Held maps have their own host timer; this only paints the existing board.
func paint_developer_repair(age:float, old_age:float)->void:
	if not game.dev_entry_built or boards>=MAX_BOARDS:
		return
	var board:=board_nodes[boards]
	var lift:=1.0-pow(1.0-clampf(age/0.50,0.0,1.0),3)
	board.visible=true
	board.position=Vector3(0,lerpf(0.04,_slot_y(boards),lift),lerpf(0.65,0.06,lift))
	board.rotation.x=lerpf(-PI*0.5,0.0,lift)
	for k in 4:
		var at:=0.58+float(k)*0.15
		var nail:Node3D=nail_nodes[boards][k]
		nail.visible=age>=at
		nail.position.z=lerpf(0.20,0.038,clampf((age-at)/0.07,0.0,1.0))
		if old_age<at and age>=at:
			nail_cue_count+=1
			nail_hit.emit(k)
			if k==0 and is_instance_valid(hammer_player):
				hammer_player.play()

func set_developer_board_state(count:int,rev:int)->void:
	if not game.dev_entry_built:
		return
	boards=count
	revision=rev
	for i in board_nodes.size():
		_sync_board(i)
	_refresh_block()

func offer_spawn(kind:String) -> bool:
	if kind!="walker" or routed_wave==game.wave or is_instance_valid(owner_actor) or not game.wave_mode or not game.horde_site_clear(start_pos):
		return false
	if not north_annex:
		return true
	if not is_instance_valid(game.paid_gate) or not game.paid_gate.is_open:
		return false
	var player_pos:Vector3=game.player.position
	return player_pos.z>=67.0 and player_pos.distance_to(position)<12.0 and not COVER.sight_clear(game,player_pos,start_pos)

func route(actor:Node3D) -> void:
	owner_actor=actor
	routed_wave=game.wave
	route_age=0.0
	next_tear=0.0
	phase=0
	actor.set_meta(&"repair_window_route",true)
	actor.set_meta(&"repair_window_id",name)

func _finish(actor:Node3D) -> void:
	actor.remove_meta(&"repair_window_route")
	actor.remove_meta(&"repair_window_id")
	actor.remove_meta(BREACH_PROGRESS)
	set_crossing(false)
	owner_actor=null

func on_crawler_conversion(actor:Node3D) -> void:
	# Keep the aperture lease only while physically crossing its threshold.
	if actor==owner_actor and phase==0:
		_finish(actor)

func step(actor:Node3D, dt:float) -> bool:
	if actor!=owner_actor:
		return false
	route_age+=dt
	actor.set_meta("recoil",move_toward(float(actor.get_meta("recoil")),0.0,dt*2.1))
	if route_age>10.0 and not crossing:
		_finish(actor)
		return false
	var goal:=outside_pos if phase==0 else inside_pos
	if phase==0 and actor.position.distance_to(outside_pos)<0.095:
		if boards<=0 and not busy:
			actor.remove_meta(BREACH_PROGRESS)
			set_crossing(true)
			phase=1
		elif not busy:
			next_tear+=dt
			var progress:=clampf(next_tear/BOARD_SWING_SECONDS,0.0,1.0)
			actor.set_meta(BREACH_PROGRESS,progress)
			# Mirror the motion in the native fallback, without opening a
			# real attack timeline or striking the player.
			game.animate_wave_visual(actor,String(actor.get_meta("kind","walker")),0.0,progress*0.80,float(actor.get_meta("recoil")),dt)
			if next_tear>=BOARD_SWING_SECONDS:
				tear_board()
				next_tear=0.0
		else:
			actor.remove_meta(BREACH_PROGRESS)
		return true
	if phase==1 and actor.position.distance_to(inside_pos)<0.095:
		_finish(actor)
		return true
	var delta:=goal-actor.position
	delta.y=0
	var walk:=delta.normalized()*minf(delta.length(),float(actor.get_meta("speed"))*dt)
	var before:=actor.position
	var to:Vector3=game.constrain_move(actor.position,actor.position+walk,phase==1,north_annex and phase==1)
	if not COVER.first_solid(game,actor.position,to).has_volume():
		actor.position=to
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(delta.x,delta.z),minf(dt*10,1.0))
	game.animate_wave_visual(actor,String(actor.get_meta("kind","walker")),1.0 if before.distance_squared_to(actor.position)>0.000001 else 0.0,-1.0,float(actor.get_meta("recoil")),dt)
	return true
