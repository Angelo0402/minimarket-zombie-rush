extends Node
## Explicit instrumented developer handshake only. No LAN interface, public
## address, matchmaking, shared gameplay state or campaign ownership.
signal changed
signal map_cancelled
signal rehearsal_poses_changed
signal prep_clock_completed
signal wave_visual_changed
signal wave_shot_private_changed
signal wave_threat_private_changed
signal wave_revive_progress_changed
signal wave_shot_effect(origin:Vector3,finish:Vector3,shooter:int)
const Rules:=preload("res://coop/coop_session.gd")
const Motion:=preload("res://coop/developer_d1_motion.gd")
const WaveVisual:=preload("res://coop/developer_d1_wave_visual.gd")
const WaveShot:=preload("res://coop/developer_d1_shot.gd")
const WaveThreat:=preload("res://coop/developer_d1_walker_threat.gd")
const WaveRevive:=preload("res://coop/developer_d1_revive.gd")
const AttackTimeline:=preload("res://zombie_attack_timeline.gd")
const LOCAL_IP:="127.0.0.1"
const DEFAULT_PORT:=24568
const PROTOCOL:=21
const D1Dogs:=preload("res://levels/d1_dog_round.gd")
const WindowRuntime:=preload("res://levels/d1_repair_window_runtime.gd")
const REPAIR_TIME:=1.18
const MercerGate:=preload("res://levels/mercer_paid_gate.gd")
const RespawnCover:=preload("res://levels/enemy_cover_navigation.gd")
const BASIC_RELOAD:=preload("res://basic_reload.gd")
const JOIN_WAIT:=6.0
const HOST_ID:=1

var role:=""
var status:="Offline"
var error_code:=""
var local_id:=0
var session:RefCounted
var confirmed:=false
var peer:WebSocketMultiplayerPeer
var api:SceneMultiplayer
var active_tree:SceneTree
var scope_path:NodePath
var join_left:=0.0
var ticker:=0.0
var revision:=0
var last_received:=-1
var requested_character:=""
var requested_preset:=0
var load_d1:=false
var load_epoch:=0
var announced_map_abort:=false
var rehearse_move:=false
var rehearsal_map:Node3D
var rehearsal_poses:Dictionary={}
var rehearsal_inputs:Dictionary={}
var motion_sequence:=0
var motion_receipt:=-1
var input_sequence:=0
var next_motion_broadcast:=0.0
var shared_prep_clock:=false
var prep_clock_state:Dictionary={}
var prep_complete_events:=0
var observe_wave:=false
var wave_visual_map:Node3D
var wave_visual_round:=0
var wave_visual_rows:Array[Dictionary]=[]
var wave_visual_pending:=0
var wave_visual_starts:=0
var wave_visual_host_ids:Dictionary={}
var wave_visual_sequence:=0
var wave_visual_receipt:=-1
var wave_visual_tick:=0.0
var rehearse_shot:=false
var wave_shot_clock:=0
var wave_shot_sequence:=0
var wave_shot_effect_seq:=0
var wave_shot_effect_seen:=0
var wave_shot_slots:Dictionary={}
var wave_shot_private:Dictionary={}
var wave_visual_retired:Array[int]=[]
var wave_visual_last_retired:Array[int]=[]
var rehearse_threat:=false
var wave_threat_slots:Dictionary={}
var wave_threat_private:Dictionary={}
var wave_threat_held:=false
var wave_threat_last_held:=false
var rehearse_revive:=false
var rehearse_wave_two:=false
var rehearse_reload:=false
var rehearse_wave_two_shot:=false
var rehearse_wave_two_threat:=false
var rehearse_next_wave_respawn:=false
var rehearse_mercer_gate:=false
var rehearse_minimarket_repair:=false
var rehearse_wave_three:=false
var rehearse_wave_three_combat:=false
var rehearse_wave_four:=false
var rehearse_wave_four_combat:=false
var rehearse_wave_five_combat:=false
var rehearse_wave_five_ammo:=false
var rehearsal_ammo_state:=0
var rehearsal_ammo_source:=0
var rehearsal_ammo_crate:Node3D
var rehearsal_ammo_age:=0.0
var window_repair_owner:=0
var window_repair_age:=-1.0
var window_sent_revision:=0
var rehearsal_gate_open:=false
var rehearsal_start_positions:Dictionary={}
var wave_revive_active:Dictionary={}
var wave_revive_receipt:Dictionary={}
var wave_revive_receipt_seq:=0
var wave_revive_receipt_seen:=0







static func options(args:PackedStringArray)->Dictionary:
	var opts:Dictionary={}
	for arg:String in args:
		if arg.begins_with("--developer-loopback="):
			var role_value:=arg.get_slice("=",1)
			if role_value in ["host","client"]:
				opts.role=role_value
		elif arg=="--loopback-load-d1":
			opts.load_d1=true
		elif arg=="--loopback-rehearse-move":
			opts.rehearse_move=true
		elif arg=="--loopback-prep-clock":
			opts.shared_prep_clock=true
		elif arg=="--loopback-wave-visual":
			opts.observe_wave=true
		elif arg=="--loopback-wave-shot":
			opts.rehearse_shot=true
		elif arg=="--loopback-wave-threat":
			opts.rehearse_threat=true
		elif arg=="--loopback-wave-revive":
			opts.rehearse_revive=true
		elif arg=="--loopback-wave-two":
			opts.rehearse_wave_two=true
		elif arg=="--loopback-wave-reload":
			opts.rehearse_reload=true
		elif arg=="--loopback-wave-two-shot":
			opts.rehearse_wave_two_shot=true
		elif arg=="--loopback-wave-two-threat":
			opts.rehearse_wave_two_threat=true
		elif arg=="--loopback-next-wave-respawn":
			opts.rehearse_next_wave_respawn=true
		elif arg=="--loopback-mercer-gate":
			opts.rehearse_mercer_gate=true
		elif arg=="--loopback-minimarket-repair":
			opts.rehearse_minimarket_repair=true
		elif arg=="--loopback-wave-three":
			opts.rehearse_wave_three=true
		elif arg=="--loopback-wave-three-combat":
			opts.rehearse_wave_three_combat=true
		elif arg=="--loopback-wave-four":
			opts.rehearse_wave_four=true
		elif arg=="--loopback-wave-four-combat":
			opts.rehearse_wave_four_combat=true
		elif arg=="--loopback-wave-five-combat":
			opts.rehearse_wave_five_combat=true
		elif arg=="--loopback-wave-five-ammo":
			opts.rehearse_wave_five_ammo=true
		elif arg.begins_with("--loopback-port="):
			var port:=arg.get_slice("=",1)
			if port.is_valid_int():
				opts.port=port.to_int()
		elif arg.begins_with("--loopback-character="):
			opts.character=arg.get_slice("=",1)
		elif arg.begins_with("--loopback-preset="):
			var preset:=arg.get_slice("=",1)
			if preset.is_valid_int():
				opts.preset=preset.to_int()
	return opts if opts.has("role") else {}

func start(opts:Dictionary)->void:
	role=String(opts.role)
	load_d1=bool(opts.get("load_d1",false))
	rehearse_move=bool(opts.get("rehearse_move",false))
	shared_prep_clock=bool(opts.get("shared_prep_clock",false))
	observe_wave=bool(opts.get("observe_wave",false))
	rehearse_shot=bool(opts.get("rehearse_shot",false))
	rehearse_threat=bool(opts.get("rehearse_threat",false))
	rehearse_revive=bool(opts.get("rehearse_revive",false))
	rehearse_wave_two=bool(opts.get("rehearse_wave_two",false))
	rehearse_reload=bool(opts.get("rehearse_reload",false))
	rehearse_wave_two_shot=bool(opts.get("rehearse_wave_two_shot",false))
	rehearse_wave_two_threat=bool(opts.get("rehearse_wave_two_threat",false))
	rehearse_next_wave_respawn=bool(opts.get("rehearse_next_wave_respawn",false))
	rehearse_mercer_gate=bool(opts.get("rehearse_mercer_gate",false))
	rehearse_minimarket_repair=bool(opts.get("rehearse_minimarket_repair",false))
	rehearse_wave_three=bool(opts.get("rehearse_wave_three",false))
	rehearse_wave_three_combat=bool(opts.get("rehearse_wave_three_combat",false))
	rehearse_wave_four=bool(opts.get("rehearse_wave_four",false))
	rehearse_wave_four_combat=bool(opts.get("rehearse_wave_four_combat",false))
	rehearse_wave_five_combat=bool(opts.get("rehearse_wave_five_combat",false))
	rehearse_wave_five_ammo=bool(opts.get("rehearse_wave_five_ammo",false))
	session=Rules.new()
	if rehearse_wave_five_ammo and not rehearse_wave_five_combat:
		_fail("wave_five_ammo_requires_combat","Wave 5 Max Ammo requires the Wave 5 combat opt-in.")
		return
	if rehearse_wave_five_combat and not rehearse_wave_four_combat:
		_fail("wave_five_combat_requires_wave_four","Wave 5 combat requires the Wave 4 combat opt-in.")
		return
	if rehearse_wave_four_combat and not rehearse_wave_four:
		_fail("wave_four_combat_requires_entry","Wave 4 combat requires the Wave 4 observation opt-in.")
		return
	if rehearse_wave_four and not rehearse_wave_three_combat:
		_fail("wave_four_requires_wave_three_combat","Wave 4 observation requires the Wave 3 combat opt-in.")
		return
	if rehearse_wave_three_combat and not rehearse_wave_three:
		_fail("wave_three_combat_requires_entry","Wave 3 combat requires the Wave 3 observation opt-in.")
		return
	if rehearse_wave_three and not rehearse_wave_two_shot:
		_fail("wave_three_requires_wave_two_shot","Wave 3 entry requires the Wave 2 handgun opt-in.")
		return
	if rehearse_minimarket_repair and not rehearse_shot:
		_fail("window_requires_handgun","Window repair requires the developer handgun opt-in.")
		return
	if rehearse_mercer_gate and not rehearse_wave_two_shot:
		_fail("mercer_gate_requires_handgun","Mercer gate requires the separate Wave 2 handgun opt-in.")
		return
	if rehearse_next_wave_respawn and not rehearse_wave_two_threat:
		_fail("respawn_requires_wave_two_threat","Next-wave respawn requires Wave 2 contact rehearsal.")
		return
	if rehearse_wave_two_threat and not rehearse_wave_two_shot:
		_fail("wave_two_threat_requires_handgun","Wave 2 contact requires Wave 2 handgun rehearsal.")
		return
	if rehearse_wave_two_shot and not rehearse_wave_two:
		_fail("wave_two_shot_requires_entry","Wave 2 handgun requires the separate Wave 2 entry opt-in.")
		return
	if rehearse_reload and not rehearse_shot:
		_fail("reload_requires_handgun","Reload rehearsal requires handgun rehearsal.")
		return
	if rehearse_wave_two and not rehearse_revive:
		_fail("wave_two_requires_revive","Wave 2 entry requires the separate revive opt-in.")
		return
	if rehearse_revive and not rehearse_threat:
		_fail("revive_requires_contact","Revive test requires the separate walker contact opt-in.")
		return
	if rehearse_threat and not rehearse_shot:
		_fail("threat_requires_handgun","Walker contact test requires the separate handgun rehearsal opt-in.")
		return
	if rehearse_shot and (not observe_wave or not rehearse_move or not load_d1 or not shared_prep_clock):
		_fail("shot_requires_rehearsal","Handgun test requires D1 loading, prep clock, movement and Wave 1 observation opt-ins.")
		return
	if observe_wave and (not load_d1 or not shared_prep_clock):
		_fail("wave_requires_prep","Wave observation requires the separate D1 load and preparation-clock opt-ins.")
		return
	if (rehearse_move or shared_prep_clock) and not load_d1:
		_fail("stage_requires_map","Movement or preparation clock requires the separate D1 loading opt-in.")
		return
	var port:=int(opts.get("port",DEFAULT_PORT))
	requested_character=String(opts.get("character","hero_a" if role=="host" else "hero_b"))
	requested_preset=int(opts.get("preset",0))
	if not Rules.valid_character(requested_character) or not Rules.valid_preset(requested_preset):
		_fail("bad_cosmetic","Invalid local character or preset.")
		return
	if port<1024 or port>65535:
		_fail("bad_port","Invalid loopback port.")
		return
	var socket:=WebSocketMultiplayerPeer.new()
	var outcome:=socket.create_server(port,LOCAL_IP) if role=="host" else socket.create_client("ws://%s:%d"%[LOCAL_IP,port])
	if outcome!=OK:
		_fail("socket_%d"%outcome,"Can’t open loopback socket (%d)."%outcome)
		return
	peer=socket
	api=SceneMultiplayer.new()
	api.allow_object_decoding=false
	api.server_relay=false
	active_tree=get_tree()
	scope_path=get_parent().get_path()
	active_tree.set_multiplayer(api,scope_path)
	api.peer_disconnected.connect(_on_peer_disconnected)
	api.connected_to_server.connect(_on_connected)
	api.connection_failed.connect(_on_connection_failed)
	api.server_disconnected.connect(_on_server_disconnected)
	if role=="host":
		local_id=HOST_ID
		var reason:String=session.join(local_id,requested_character,requested_preset)
		if not reason.is_empty():
			_fail(reason,"Host look was rejected.")
			return
		status="Listening on loopback only."
		confirmed=true
	else:
		status="Connecting to local host…"
		join_left=JOIN_WAIT
	api.multiplayer_peer=peer
	set_process(true)
	changed.emit()

func _process(dt:float)->void:
	if peer==null:
		return
	if role=="host":
		if session.phase=="lobby" and session.present_count()>=Rules.MIN_PLAYERS:
			session.tick(dt)
			ticker+=dt
			if ticker>=0.25 or session.phase!="lobby":
				ticker=0.0
				_broadcast()
		elif load_d1 and session.phase=="loading":
			session.tick(dt)
			if session.phase=="aborted":
				_abort_map("map_load_timeout","District load timed out.")
	elif not confirmed and join_left>0.0:
		join_left-=dt
		if join_left<=0.0:
			_fail("timeout","Local host did not confirm a seat.")

func _on_connected()->void:
	if role!="client" or api==null:
		return
	local_id=api.get_unique_id()
	status="Connected; validating seat…"
	rpc_id(HOST_ID,"_join",PROTOCOL,requested_character,requested_preset,load_d1,rehearse_move,shared_prep_clock,observe_wave,rehearse_shot,rehearse_threat,rehearse_revive,rehearse_wave_two,rehearse_reload,rehearse_wave_two_shot,rehearse_wave_two_threat,rehearse_next_wave_respawn,rehearse_mercer_gate,rehearse_minimarket_repair,rehearse_wave_three,rehearse_wave_three_combat,rehearse_wave_four,rehearse_wave_four_combat,rehearse_wave_five_combat,rehearse_wave_five_ammo)
	changed.emit()

func _on_connection_failed()->void:
	_fail("connect_failed","Couldn’t connect to the local host.")

func _on_server_disconnected()->void:
	if load_d1 and load_epoch>0:
		_abort_map("host_disconnected","Local host disconnected during district staging.")
	else:
		_fail("host_disconnected","Local host disconnected.")

func _on_peer_disconnected(id:int)->void:
	if role!="host" or peer==null or session.seat_of(id).is_empty():
		return
	if load_d1 and load_epoch>0:
		_abort_map("peer_disconnected","Local peer left district staging.")
		return
	var old_seats:Array=session.seats.duplicate(true)
	var next:=Rules.new()
	for seat:Dictionary in old_seats:
		if int(seat.peer)!=id:
			next.join(int(seat.peer),String(seat.character),int(seat.preset))
	session=next
	_broadcast()

func request_look(character:String,preset:int)->void:
	if not confirmed or local_id<=0 or not Rules.valid_character(character) or not Rules.valid_preset(preset):
		return
	if role=="host":
		var reason:String=session.set_look(local_id,character,preset)
		error_code=reason
		_broadcast()
	else:
		error_code=""
		rpc_id(HOST_ID,"_look",character,preset)

func send_ready(ready:bool)->void:
	if not confirmed or local_id<=0:
		return
	if role=="host":
		var reason:String=session.set_ready(local_id,ready)
		error_code=reason
		_broadcast()
	else:
		error_code=""
		rpc_id(HOST_ID,"_ready_intent",ready)

@rpc("any_peer","call_remote","reliable")
func _join(version:int,character:String,preset:int,wants_load_d1:bool,wants_move:bool,wants_clock:bool,wants_wave:bool,wants_shot:bool,wants_threat:bool,wants_revive:bool,wants_wave_two:bool,wants_reload:bool,wants_wave_two_shot:bool,wants_wave_two_threat:bool,wants_respawn:bool,wants_gate:bool,wants_repair:bool,wants_wave_three:bool,wants_wave_three_combat:bool,wants_wave_four:bool,wants_wave_four_combat:bool,wants_wave_five_combat:bool,wants_wave_five_ammo:bool)->void:
	if role!="host" or api==null:
		return
	var sender:=api.get_remote_sender_id()
	if sender<=HOST_ID:
		return
	var reason:=""
	if version!=PROTOCOL:
		reason="protocol"
	elif wants_load_d1!=load_d1 or wants_move!=rehearse_move or wants_clock!=shared_prep_clock or wants_wave!=observe_wave or wants_shot!=rehearse_shot or wants_threat!=rehearse_threat or wants_revive!=rehearse_revive or wants_wave_two!=rehearse_wave_two or wants_reload!=rehearse_reload or wants_wave_two_shot!=rehearse_wave_two_shot or wants_wave_two_threat!=rehearse_wave_two_threat or wants_respawn!=rehearse_next_wave_respawn or wants_gate!=rehearse_mercer_gate or wants_repair!=rehearse_minimarket_repair or wants_wave_three!=rehearse_wave_three or wants_wave_three_combat!=rehearse_wave_three_combat or wants_wave_four!=rehearse_wave_four or wants_wave_four_combat!=rehearse_wave_four_combat or wants_wave_five_combat!=rehearse_wave_five_combat or wants_wave_five_ammo!=rehearse_wave_five_ammo:
		reason="mode_mismatch"
	elif load_d1 and session.present_count()>=Rules.MIN_PLAYERS and session.seat_of(sender).is_empty():
		reason="map_test_full"
	else:
		reason=session.join(sender,character,preset)
	if reason.is_empty():
		_broadcast()
	else:
		rpc_id(sender,"_rejected",reason,true)

@rpc("any_peer","call_remote","reliable")
func _look(character:String,preset:int)->void:
	if role!="host" or api==null:
		return
	var sender:=api.get_remote_sender_id()
	if sender<=HOST_ID:
		return
	var reason:String=session.set_look(sender,character,preset)
	if reason.is_empty():
		_broadcast()
	else:
		rpc_id(sender,"_rejected",reason,false)

@rpc("any_peer","call_remote","reliable")
func _ready_intent(ready:bool)->void:
	if role!="host" or api==null:
		return
	var sender:=api.get_remote_sender_id()
	if sender<=HOST_ID:
		return
	var reason:String=session.set_ready(sender,ready)
	if reason.is_empty():
		_broadcast()
	else:
		rpc_id(sender,"_rejected",reason,false)

@rpc("authority","call_remote","reliable")
func _rejected(reason:String,initial:bool)->void:
	if role!="client":
		return
	error_code=reason
	if initial:
		_fail(reason,"Local host rejected the seat: %s."%reason)
	else:
		changed.emit()

func confirm_local_map(epoch:int)->void:
	if not load_d1 or not confirmed or epoch<=0 or epoch!=load_epoch or session.phase!="loading":
		return
	if role=="host":
		if session.mark_loaded(local_id).is_empty():
			_broadcast()
	else:
		rpc_id(HOST_ID,"_loaded",epoch)

@rpc("any_peer","call_remote","reliable")
func _loaded(epoch:int)->void:
	if role!="host" or api==null or not load_d1 or epoch<=0 or epoch!=load_epoch or session.phase!="loading":
		return
	var sender:=api.get_remote_sender_id()
	var seat:Dictionary=session.seat_of(sender)
	if sender<=HOST_ID or seat.is_empty() or bool(seat.loaded):
		return
	if session.mark_loaded(sender).is_empty():
		_broadcast()

func abort_local_map(reason:String)->void:
	if load_d1 and load_epoch>0:
		_abort_map("map_init_failed",reason)

func _abort_map(code:String,notice:String)->void:
	if announced_map_abort:
		return
	announced_map_abort=true
	_fail(code,notice)
	map_cancelled.emit()

func _broadcast()->void:
	if peer==null or api==null:
		return
	if load_d1 and session.phase=="loading" and load_epoch==0:
		load_epoch=revision+1
	revision+=1
	_arm_prep_clock()
	status=_status_for_session()
	var snapshot:Dictionary=session.snapshot()
	if not prep_clock_state.is_empty():
		snapshot["developer_prep_clock"]=prep_clock_state.duplicate()
	for seat:Dictionary in session.seats:
		var id:=int(seat.peer)
		if id!=HOST_ID and api.get_peers().has(id):
			rpc_id(id,"_snapshot",PROTOCOL,revision,load_epoch,snapshot)
	changed.emit()

@rpc("authority","call_remote","reliable")
func _snapshot(version:int,sequence:int,epoch:int,data:Dictionary)->void:
	if role!="client" or version!=PROTOCOL or sequence<=last_received or not _valid_snapshot(data,epoch):
		return
	load_epoch=epoch
	session.apply_snapshot(data)
	if shared_prep_clock and data.has("developer_prep_clock"):
		var already_complete:=bool(prep_clock_state.get("complete",false))
		prep_clock_state=(data.developer_prep_clock as Dictionary).duplicate()
		if bool(prep_clock_state.complete) and not already_complete:
			_mark_prep_complete()
	last_received=sequence
	confirmed=true
	join_left=0.0
	status=_status_for_session()
	changed.emit()

func _valid_snapshot(data:Dictionary,epoch:int)->bool:
	var seats:Variant=data.get("seats")
	var phase:Variant=data.get("phase")
	var left:Variant=data.get("lobby_left")
	if not seats is Array or seats.is_empty() or seats.size()>Rules.MAX_SEATS or not phase in ["lobby","loading","prep"] or not left is float or not is_finite(left) or left<0.0 or left>Rules.LOBBY_SECONDS:
		return false
	if not load_d1 and (epoch!=0 or phase=="prep"):
		return false
	if load_d1 and ((phase=="lobby" and epoch!=0) or (phase!="lobby" and (epoch<=0 or seats.size()!=Rules.MIN_PLAYERS)) or (load_epoch!=0 and epoch!=load_epoch)):
		return false
	if shared_prep_clock and phase=="prep":
		if not _valid_clock(data.get("developer_prep_clock"),epoch):
			return false
	elif data.has("developer_prep_clock"):
		return false
	var identities:Dictionary={}
	var characters:Dictionary={}
	for seat:Variant in seats:
		if not seat is Dictionary:
			return false
		var id:Variant=seat.get("peer")
		var character:Variant=seat.get("character")
		var preset:Variant=seat.get("preset")
		if not id is int or id<=0 or identities.has(id) or not character is String or characters.has(character) or not Rules.valid_character(character) or not preset is int or not Rules.valid_preset(preset) or not seat.get("ready") is bool or not seat.get("loaded") is bool:
			return false
		if (not load_d1 or phase=="lobby") and seat.loaded:
			return false
		if phase=="prep" and not seat.loaded:
			return false
		identities[id]=true
		characters[character]=true
	return identities.has(HOST_ID) and identities.has(local_id)

func _arm_prep_clock()->void:
	if not shared_prep_clock or role!="host" or load_epoch<=0 or session.phase!="prep" or not prep_clock_state.is_empty():
		return
	var hz:=Engine.physics_ticks_per_second
	var total:=int(Rules.PREP_SECONDS)*hz
	prep_clock_state={"epoch":load_epoch,"hz":hz,"total_ticks":total,"ticks":total,"complete":false}

func _valid_clock(value:Variant,epoch:int)->bool:
	if not value is Dictionary:
		return false
	var hz:Variant=value.get("hz")
	var ticks:Variant=value.get("ticks")
	var total:Variant=value.get("total_ticks")
	var complete:Variant=value.get("complete")
	if value.get("epoch")!=epoch or not hz is int or hz<1 or hz>1000 or not total is int or total!=int(Rules.PREP_SECONDS)*hz or not ticks is int or ticks<0 or ticks>total or not complete is bool or complete!=(ticks==0):
		return false
	return prep_clock_state.is_empty() or (hz==prep_clock_state.hz and total==prep_clock_state.total_ticks and ticks<=prep_clock_state.ticks)

func _advance_prep_clock()->void:
	if prep_clock_state.is_empty() or bool(prep_clock_state.complete):
		return
	prep_clock_state.ticks=maxi(0,int(prep_clock_state.ticks)-1)
	var tick_left:=int(prep_clock_state.ticks)
	if tick_left==0:
		prep_clock_state.complete=true
		_mark_prep_complete()
	# Four status snapshots per second, except the final ack is immediate.
	if tick_left==0 or tick_left%maxi(1,ceili(float(prep_clock_state.hz)/4.0))==0:
		_broadcast()

func _mark_prep_complete()->void:
	if prep_complete_events==0:
		prep_complete_events=1
		prep_clock_completed.emit()

func _status_for_session()->String:
	if load_d1 and session.phase=="prep":
		if shared_prep_clock:
			return "Shared preparation complete. Combat is still off." if bool(prep_clock_state.get("complete",false)) else "Shared preparation clock. Combat is still off."
		return "Loopback movement rehearsal. Combat and economy are off." if rehearse_move else "Both local districts loaded. Shared gameplay is off."
	if load_d1 and session.phase=="loading":
		return "Initializing separate local districts."
	if session.phase=="loading":
		return "Local ready check complete; gameplay is not connected." if session.start_reason=="all_ready" else "Local lobby timer expired; gameplay is not connected."
	if session.present_count()>=Rules.MIN_PLAYERS:
		return "Loopback connected. This test stays in the lobby."
	return "Listening on loopback only."

func _fail(code:String,notice:String)->void:
	status=notice
	error_code=code
	if session!=null and role=="client":
		session=Rules.new()
	confirmed=false
	local_id=0
	join_left=0.0
	# Socket callbacks are dispatched inside SceneMultiplayer.poll(). Do not
	# remove that API from the SceneTree while the poll stack is active.
	set_process(false)
	stop.call_deferred()
	changed.emit()

func attach_rehearsal_map(held_map:Node3D,epoch:int)->void:
	if not rehearse_move or epoch<=0 or epoch!=load_epoch or session.phase!="prep" or not is_instance_valid(held_map) or not held_map.dev_entry_built:
		return
	rehearsal_map=held_map
	if role=="host" and rehearsal_poses.is_empty():
		var entry:Vector3=held_map.player.position
		for i in session.seats.size():
			var id:=int(session.seats[i].peer)
			var mark:=entry+Vector3(-0.56 if i==0 else 0.56,0,0)
			rehearsal_poses[id]={"position":mark,"yaw":0.0}
			if rehearse_next_wave_respawn:
				rehearsal_start_positions[id]=mark
			if rehearse_revive:
				rehearsal_poses[id].stance="alive"
		_send_poses()

func submit_rehearsal_input(intent:Vector2,yaw:float,pitch:=0.0,revive:=false)->void:
	if not rehearse_move or not confirmed or load_epoch<=0 or session.phase!="prep" or not _valid_intent(intent,yaw,pitch):
		return
	input_sequence+=1
	if role=="host":
		_accept_motion(local_id,input_sequence,intent,yaw,pitch,revive)
	elif peer!=null:
		rpc_id(HOST_ID,"_motion_intent",load_epoch,input_sequence,intent,yaw,pitch,revive)

func _valid_intent(intent:Vector2,yaw:float,pitch:float)->bool:
	return intent.is_finite() and intent.length_squared()<=1.001 and is_finite(yaw) and absf(yaw)<=PI+0.001 and is_finite(pitch) and pitch>=-0.271 and pitch<=0.261

@rpc("any_peer","call_remote","reliable")
func _motion_intent(epoch:int,sequence:int,intent:Vector2,yaw:float,pitch:float,revive:bool)->void:
	if role!="host" or not rehearse_move or api==null or epoch!=load_epoch or session.phase!="prep" or not _valid_intent(intent,yaw,pitch):
		return
	var id:=api.get_remote_sender_id()
	if id>HOST_ID:
		_accept_motion(id,sequence,intent,yaw,pitch,revive)

func _accept_motion(id:int,sequence:int,intent:Vector2,yaw:float,pitch:float,revive:bool)->void:
	var seat:Dictionary=session.seat_of(id)
	if seat.is_empty() or not bool(seat.loaded) or not rehearsal_poses.has(id) or sequence<=0:
		return
	if rehearse_next_wave_respawn and bool((wave_threat_slots.get(id,{}) as Dictionary).get("eliminated",false)):
		return
	var last:Dictionary=rehearsal_inputs.get(id,{})
	if sequence<=int(last.get("sequence",0)):
		return
	rehearsal_inputs[id]={"sequence":sequence,"intent":intent.limit_length(),"yaw":yaw,"pitch":pitch,"revive":revive and rehearse_revive,"expires":Time.get_ticks_msec()+Motion.IDLE_MSEC}

func _physics_process(dt:float)->void:
	if peer==null or role!="host" or session.phase!="prep":
		return
	if shared_prep_clock:
		_advance_prep_clock()
	if observe_wave:
		_advance_wave_visual(dt)
	if handgun_round_active():
		wave_shot_clock+=1
		if rehearsal_ammo_state==1:
			_advance_developer_ammo(dt)
		if rehearse_reload:
			_tick_handgun_reload()
		if rehearse_revive and threat_round_active() and not wave_threat_held:
			_advance_revive()
	if wave_threat_held or not rehearse_move or not is_instance_valid(rehearsal_map) or rehearsal_poses.is_empty():
		return
	var now:=Time.get_ticks_msec()
	for id:int in rehearsal_poses:
		var intent:Dictionary=rehearsal_inputs.get(id,{})
		if intent.is_empty() or now>int(intent.expires):
			continue
		var pose:Dictionary=rehearsal_poses[id]
		pose.yaw=float(intent.yaw)
		var pace:=Motion.SPEED
		if rehearse_revive and wave_threat_slots.has(id):
			var patient:Dictionary=wave_threat_slots[id]
			if bool(patient.eliminated):
				continue
			if bool(patient.down):
				pace=WaveRevive.CRAWL_SPEED
		pose.position=Motion.step(rehearsal_map,pose.position,intent.intent,pose.yaw,dt,pace)
	next_motion_broadcast+=dt
	if next_motion_broadcast>=Motion.SNAP_SECONDS:
		next_motion_broadcast=0.0
		_send_poses()

func _send_poses()->void:
	if api==null or peer==null:
		return
	motion_sequence+=1
	for seat:Dictionary in session.seats:
		var id:=int(seat.peer)
		if id!=HOST_ID and api.get_peers().has(id):
			rpc_id(id,"_motion_state",load_epoch,motion_sequence,rehearsal_poses)
	rehearsal_poses_changed.emit()

@rpc("authority","call_remote","reliable")
func _motion_state(epoch:int,sequence:int,poses:Dictionary)->void:
	if role!="client" or not rehearse_move or epoch!=load_epoch or session.phase!="prep" or sequence<=motion_receipt or poses.size()!=session.seats.size():
		return
	for seat:Dictionary in session.seats:
		var incoming:Variant=poses.get(int(seat.peer))
		if not incoming is Dictionary or not seat.loaded:
			return
		var point:Variant=incoming.get("position")
		var yaw:Variant=incoming.get("yaw")
		if rehearse_revive and not incoming.get("stance") in ["alive","down","out"]:
			return
		if not point is Vector3 or not point.is_finite() or absf(point.y)>0.01 or point.x<-24.0 or point.x>15.0 or point.z<-8.0 or point.z>81.0 or not yaw is float or not is_finite(yaw) or absf(yaw)>PI+0.001:
			return
	rehearsal_poses=poses.duplicate(true)
	motion_receipt=sequence
	rehearsal_poses_changed.emit()

func attach_wave_visual_map(held_map:Node3D,epoch:int)->void:
	if observe_wave and epoch==load_epoch and epoch>0 and session.phase=="prep" and is_instance_valid(held_map) and held_map.dev_entry_built:
		wave_visual_map=held_map

func _advance_wave_visual(dt:float)->void:
	if not is_instance_valid(wave_visual_map) or not bool(prep_clock_state.get("complete",false)):
		return
	if wave_visual_starts==0:
		if not WaveVisual.start_host(wave_visual_map):
			_abort_map("wave_visual_start_failed","The held District 1 roster could not initialize.")
			return
		wave_visual_starts=1
		wave_visual_round=WaveVisual.ROUND
		_send_wave_visual()
		if rehearse_shot:
			for seat:Dictionary in session.seats:
				var id:=int(seat.peer)
				wave_shot_slots[id]={"clip":WaveShot.CLIP,"balance":0,"kills":0,"accepted":0,"last_hit_id":0,"last_input":0,"next_tick":0}
				if rehearse_reload or rehearse_next_wave_respawn or rehearse_mercer_gate or rehearse_minimarket_repair or rehearse_wave_five_ammo:
					wave_shot_slots[id].merge({"reload_until":0,"reloads":0,"magazine_base":0,"shot_rev":-1})
				if rehearse_next_wave_respawn:
					wave_shot_slots[id].respawns=0
				if rehearse_mercer_gate:
					wave_shot_slots[id].gate_spent=0
				if rehearse_minimarket_repair:
					wave_shot_slots[id].board_earnings=0
				if rehearse_wave_five_ammo:
					wave_shot_slots[id].max_ammo=0
				_send_private_shot(id)
				if rehearse_threat:
					wave_threat_slots[id]={"hp":100,"hits":0,"source_id":0,"down":false,"direction":Vector3.ZERO}
					if rehearse_revive:
						wave_threat_slots[id].merge({"rev":0,"revives":0,"eliminated":false,"down_tick":0})
					if rehearse_next_wave_respawn:
						wave_threat_slots[id].merge({"respawns":0,"respawn_round":0})
					_send_private_threat(id)
	if wave_threat_held:
		return
	if rehearse_wave_two and wave_visual_round==WaveVisual.ROUND and wave_visual_map.wave_actors.is_empty() and wave_visual_map.wave_queue.is_empty() and wave_visual_retired.size()==WaveVisual.ROUND_ONE_TOTAL and wave_visual_host_ids.size()==WaveVisual.ROUND_ONE_TOTAL:
		if not WaveVisual.start_host(wave_visual_map,WaveVisual.ROUND_TWO):
			_abort_map("wave_two_start_failed","The held District 1 second roster could not initialize.")
			return
		if rehearse_reload and not rehearse_wave_two_shot:
			_cancel_handgun_reloads()
		if rehearse_minimarket_repair and window_repair_owner!=0:
			var window:Node3D=wave_visual_map.repair_window
			window_repair_owner=0
			window_repair_age=-1.0
			window.busy=false
			window.set_developer_board_state(window.boards,window.revision)
			_send_window_state(false)
		wave_visual_starts=2
		wave_visual_round=WaveVisual.ROUND_TWO
		wave_visual_tick=0.0
		_clear_revive()
		_send_wave_visual() # Ordered before the private R2 receipts.
		if rehearse_next_wave_respawn:
			_respawn_eliminated_for_round_two()
		return
	if rehearse_wave_three and wave_visual_starts==2 and wave_visual_map.wave_actors.is_empty() and wave_visual_map.wave_queue.is_empty() and wave_visual_retired.size()==WaveVisual.MAX_ACTOR_ID and wave_visual_host_ids.size()==WaveVisual.MAX_ACTOR_ID:
		if not WaveVisual.start_host(wave_visual_map,WaveVisual.ROUND_THREE):
			_abort_map("wave_three_start_failed","The held District 1 third roster could not initialize.")
			return
		if rehearse_reload and not rehearse_wave_three_combat:
			_cancel_handgun_reloads()
		_clear_revive()
		wave_visual_starts=3
		wave_visual_round=WaveVisual.ROUND_THREE
		wave_visual_tick=0.0
		_send_wave_visual()
		return
	if rehearse_wave_four and wave_visual_starts==3 and wave_visual_map.wave_actors.is_empty() and wave_visual_map.wave_queue.is_empty() and wave_visual_retired.size()==WaveVisual.ROUND_THREE_MAX_ID and wave_visual_host_ids.size()==WaveVisual.ROUND_THREE_MAX_ID:
		if not WaveVisual.start_host(wave_visual_map,WaveVisual.ROUND_FOUR):
			_abort_map("wave_four_start_failed","The held District 1 fourth roster could not initialize.")
			return
		if rehearse_reload and not rehearse_wave_four_combat:
			_cancel_handgun_reloads()
		_clear_revive()
		wave_visual_starts=4
		wave_visual_round=WaveVisual.ROUND_FOUR
		wave_visual_tick=0.0
		_send_wave_visual()
		return
	if rehearse_wave_four_combat and wave_visual_starts==4 and wave_visual_map.wave_actors.is_empty() and wave_visual_map.wave_queue.is_empty() and wave_visual_retired.size()==WaveVisual.ROUND_FOUR_MAX_ID and wave_visual_host_ids.size()==WaveVisual.ROUND_FOUR_MAX_ID:
		if not WaveVisual.start_host(wave_visual_map,WaveVisual.ROUND_FIVE):
			_abort_map("wave_five_start_failed","The held District 1 dog roster could not initialize.")
			return
		if rehearse_reload and not rehearse_wave_five_combat:
			_cancel_handgun_reloads()
		_clear_revive()
		wave_visual_starts=5
		wave_visual_round=WaveVisual.ROUND_FIVE
		wave_visual_tick=0.0
		_send_wave_visual()
		return
	WaveVisual.advance_host(wave_visual_map,dt,_step_repair_window_actor if rehearse_minimarket_repair else (_step_walker_contact if threat_round_active() else Callable()))
	if rehearse_minimarket_repair:
		_advance_minimarket_repair(dt)
	wave_visual_tick+=dt
	if wave_visual_tick>=WaveVisual.TICK_SECONDS:
		wave_visual_tick=0.0
		_send_wave_visual()

func _respawn_eliminated_for_round_two()->void:
	if not rehearse_next_wave_respawn or wave_visual_starts!=2 or wave_threat_held or not is_instance_valid(wave_visual_map):
		return
	if not wave_threat_slots.values().any(func(st:Dictionary)->bool: return int(st.hp)>0):
		return
	for id:int in wave_threat_slots:
		var hp:Dictionary=wave_threat_slots[id]
		if not bool(hp.eliminated) or int(hp.respawns)!=0 or not rehearsal_start_positions.has(id) or not rehearsal_poses.has(id) or not wave_shot_slots.has(id):
			continue
		var seat:Dictionary=session.seat_of(id)
		if seat.is_empty() or not seat.loaded:
			continue
		var mark:=_safe_respawn_mark(id)
		if not mark.is_finite():
			push_warning("No clear authored team-start spawn for eliminated developer seat.")
			continue
		var shot:Dictionary=wave_shot_slots[id]
		shot.merge({"clip":WaveShot.CLIP,"magazine_base":int(shot.accepted),"reload_until":0,"next_tick":wave_shot_clock,"respawns":1},true)
		hp.merge({"hp":100,"down":false,"eliminated":false,"down_tick":0,"direction":Vector3.ZERO,"rev":int(hp.rev)+1,"respawns":1,"respawn_round":WaveVisual.ROUND_TWO},true)
		rehearsal_poses[id].position=mark
		rehearsal_poses[id].stance="alive"
		_neutralize_respawn_controls(id)
		_send_private_shot(id) # Validate against the last eliminated receipt.
		_send_private_threat(id)
		_send_poses()

func _neutralize_respawn_controls(id:int)->void:
	if rehearsal_inputs.has(id):
		rehearsal_inputs[id].intent=Vector2.ZERO
		rehearsal_inputs[id].revive=false
		rehearsal_inputs[id].expires=0

func _safe_respawn_mark(id:int)->Vector3:
	var mark:Vector3=rehearsal_start_positions[id]
	var outward:=Vector3(-0.85 if mark.x<0.0 else 0.85,0,0)
	for sample:Vector3 in [mark,mark+outward,mark+Vector3(0,0,0.9),mark+outward+Vector3(0,0,0.9)]:
		var candidate:Vector3=wave_visual_map.constrain_move(sample,sample)
		if candidate.distance_to(sample)>0.02 or not RespawnCover.sight_clear(wave_visual_map,sample,sample):
			continue
		var occupied:=false
		for other:int in rehearsal_poses:
			var p:Vector3=rehearsal_poses[other].position
			if other!=id and String(rehearsal_poses[other].get("stance","alive"))!="out" and p.distance_to(sample)<0.72:
				occupied=true
		for actor:Node3D in wave_visual_map.wave_actors:
			if is_instance_valid(actor) and actor.position.distance_to(sample)<1.65:
				occupied=true
		if not occupied:
			return sample
	return Vector3.INF

func _send_wave_visual()->void:
	if api==null or peer==null:
		return
	var rows:=WaveVisual.gather(wave_visual_map,wave_visual_host_ids,rehearse_shot,rehearse_threat)
	var pending:int=wave_visual_map.wave_queue.size()
	# Stop identical snapshots once emergence and the real queue settle.
	if wave_visual_sequence>0 and rows==wave_visual_rows and pending==wave_visual_pending and wave_visual_last_retired==wave_visual_retired and wave_threat_last_held==wave_threat_held:
		return
	wave_visual_rows=rows
	wave_visual_pending=pending
	wave_visual_last_retired=wave_visual_retired.duplicate()
	wave_threat_last_held=wave_threat_held
	wave_visual_sequence+=1
	for seat:Dictionary in session.seats:
		var id:=int(seat.peer)
		if id!=HOST_ID and api.get_peers().has(id):
			rpc_id(id,"_wave_visual_state",load_epoch,wave_visual_sequence,wave_visual_round,pending,rows,wave_visual_retired,wave_threat_held)
	wave_visual_changed.emit()

@rpc("authority","call_remote","reliable")
func _wave_visual_state(epoch:int,sequence:int,round_index:int,pending:int,rows:Array,retired:Array,threat_held:bool)->void:
	if role!="client" or not observe_wave or epoch!=load_epoch or session.phase!="prep" or not bool(prep_clock_state.get("complete",false)) or sequence<=wave_visual_receipt or (rows.is_empty() and retired.is_empty()) or rows.size()>WaveVisual.CAP or pending<0 or pending>(WaveVisual.ROUND_FIVE_TOTAL if round_index==WaveVisual.ROUND_FIVE else WaveVisual.CAP):
		return
	var entering_two:=round_index==WaveVisual.ROUND_TWO and wave_visual_round==WaveVisual.ROUND
	if round_index==WaveVisual.ROUND_THREE:
		if not rehearse_wave_three or wave_visual_round<WaveVisual.ROUND_TWO or (threat_held and (not rehearse_wave_three_combat or wave_visual_round!=WaveVisual.ROUND_THREE)):
			return
		if wave_visual_round==WaveVisual.ROUND_TWO and (not wave_visual_rows.is_empty() or wave_visual_pending!=0 or wave_visual_retired.size()!=WaveVisual.MAX_ACTOR_ID):
			return
	if round_index==WaveVisual.ROUND_FOUR:
		if not rehearse_wave_four or wave_visual_round<WaveVisual.ROUND_THREE or (threat_held and (not rehearse_wave_four_combat or wave_visual_round!=WaveVisual.ROUND_FOUR)):
			return
		if wave_visual_round==WaveVisual.ROUND_THREE and (not wave_visual_rows.is_empty() or wave_visual_pending!=0 or wave_visual_retired.size()!=WaveVisual.ROUND_THREE_MAX_ID):
			return
	if round_index==WaveVisual.ROUND_FIVE:
		if not rehearse_wave_four_combat or wave_visual_round<WaveVisual.ROUND_FOUR or (threat_held and (not rehearse_wave_five_combat or wave_visual_round!=WaveVisual.ROUND_FIVE)):
			return
		if wave_visual_round==WaveVisual.ROUND_FOUR and (not wave_visual_rows.is_empty() or wave_visual_pending!=0 or wave_visual_retired.size()!=WaveVisual.ROUND_FOUR_MAX_ID):
			return
	if not (round_index in [WaveVisual.ROUND,WaveVisual.ROUND_TWO,WaveVisual.ROUND_THREE,WaveVisual.ROUND_FOUR,WaveVisual.ROUND_FIVE]) or round_index<wave_visual_round or (round_index==WaveVisual.ROUND_TWO and (not rehearse_wave_two or wave_visual_round==0 or (threat_held and (not rehearse_wave_two_threat or entering_two)))):
		return
	if entering_two and (not wave_visual_rows.is_empty() or wave_visual_pending!=0 or wave_visual_retired.size()!=WaveVisual.ROUND_ONE_TOTAL):
		return
	if (threat_held and not rehearse_threat) or (wave_threat_held and not threat_held):
		return
	var total:=rows.size()+pending+retired.size()
	var expected_total:=[0,WaveVisual.ROUND_ONE_TOTAL,WaveVisual.MAX_ACTOR_ID,WaveVisual.ROUND_THREE_MAX_ID,WaveVisual.ROUND_FOUR_MAX_ID,WaveVisual.ROUND_FIVE_MAX_ID][round_index] as int
	var combat_two:=round_index==WaveVisual.ROUND_TWO and rehearse_wave_two_shot and not entering_two
	var combat_three:=round_index==WaveVisual.ROUND_THREE and rehearse_wave_three_combat and wave_visual_round==WaveVisual.ROUND_THREE
	var combat_four:=round_index==WaveVisual.ROUND_FOUR and rehearse_wave_four_combat and wave_visual_round==WaveVisual.ROUND_FOUR
	var combat_five:=round_index==WaveVisual.ROUND_FIVE and rehearse_wave_five_combat and wave_visual_round==WaveVisual.ROUND_FIVE
	var retired_limit:=WaveVisual.ROUND_FIVE_MAX_ID if combat_five else (WaveVisual.ROUND_FOUR_MAX_ID if combat_four or round_index==WaveVisual.ROUND_FIVE else (WaveVisual.ROUND_THREE_MAX_ID if combat_three or round_index==WaveVisual.ROUND_FOUR else (WaveVisual.MAX_ACTOR_ID if combat_two or round_index==WaveVisual.ROUND_THREE else WaveVisual.ROUND_ONE_TOTAL)))
	if total!=expected_total or (round_index==WaveVisual.ROUND_FIVE and (retired.size()<WaveVisual.ROUND_FOUR_MAX_ID or retired.size()>retired_limit)) or (round_index==WaveVisual.ROUND_FOUR and (retired.size()<WaveVisual.ROUND_THREE_MAX_ID or retired.size()>retired_limit)) or (round_index==WaveVisual.ROUND_THREE and (retired.size()<WaveVisual.MAX_ACTOR_ID or retired.size()>retired_limit)) or (round_index==WaveVisual.ROUND_TWO and (retired.size()<WaveVisual.ROUND_ONE_TOTAL or retired.size()>retired_limit)) or (not rehearse_shot and not retired.is_empty()):
		return
	var accepted_retired:Array[int]=[]
	for id:Variant in retired:
		if not id is int or id<=0 or id>retired_limit or accepted_retired.has(id):
			return
		accepted_retired.append(id)
	for old_id:int in wave_visual_retired:
		if not accepted_retired.has(old_id):
			return
	var previous:Dictionary={}
	for old:Dictionary in wave_visual_rows:
		previous[int(old.id)]=old
	var seen:Dictionary={}
	var accepted:Array[Dictionary]=[]
	for raw:Variant in rows:
		if not raw is Dictionary or not WaveVisual.valid_row(raw) or seen.has(raw.id) or accepted_retired.has(int(raw.id)):
			return
		if (round_index==WaveVisual.ROUND and int(raw.id)>WaveVisual.ROUND_ONE_TOTAL) or (round_index==WaveVisual.ROUND_TWO and int(raw.id)<=WaveVisual.ROUND_ONE_TOTAL):
			return
		if (round_index==WaveVisual.ROUND_TWO and int(raw.id)>WaveVisual.MAX_ACTOR_ID) or (round_index==WaveVisual.ROUND_THREE and (int(raw.id)<=WaveVisual.MAX_ACTOR_ID or int(raw.id)>WaveVisual.ROUND_THREE_MAX_ID)) or (round_index==WaveVisual.ROUND_FOUR and (int(raw.id)<=WaveVisual.ROUND_THREE_MAX_ID or int(raw.id)>WaveVisual.ROUND_FOUR_MAX_ID)) or (round_index==WaveVisual.ROUND_FIVE and int(raw.id)<=WaveVisual.ROUND_FOUR_MAX_ID):
			return
		if round_index==WaveVisual.ROUND_TWO and not (String(raw.kind) in ["walker","runner"]):
			return
		if (String(raw.kind)=="dog")!=(round_index==WaveVisual.ROUND_FIVE):
			return
		var max_hp:=2 if String(raw.kind)=="runner" else (8 if String(raw.kind)=="brute" else (4 if String(raw.kind)=="dog" else 3))
		if rehearse_shot and (not raw.get("hp") is int or int(raw.hp)<1 or int(raw.hp)>max_hp):
			return
		if rehearse_threat:
			var attack:Variant=raw.get("attack")
			var stride:Variant=raw.get("stride")
			var attack_limit:=0.70 if String(raw.kind) in ["runner","dog"] else (1.31 if String(raw.kind)=="brute" else 0.93)
			if not attack is float or not is_finite(attack) or (attack!=-1.0 and (attack<0.0 or attack>attack_limit)) or not stride is float or not is_finite(stride) or stride<0.0 or stride>1.0:
				return
		var old:Dictionary=previous.get(int(raw.id),{})
		if rehearse_shot and not old.is_empty() and int(raw.hp)>int(old.hp):
			return
		if not old.is_empty() and (raw.kind!=old.kind or raw.variant!=old.variant or (float(old.entry)<0.0 and float(raw.entry)>=0.0) or (float(raw.entry)>=0.0 and float(raw.entry)<float(old.entry))):
			return
		seen[raw.id]=true
		accepted.append(raw)
	for old_id:int in previous:
		if not seen.has(old_id) and not accepted_retired.has(old_id):
			return
	wave_visual_receipt=sequence
	wave_visual_round=round_index
	wave_visual_rows=accepted
	wave_visual_pending=pending
	wave_visual_retired=accepted_retired
	wave_threat_held=threat_held
	wave_visual_starts=round_index
	wave_visual_changed.emit()

func _combat_id_in_current_round(id:int)->bool:
	if wave_visual_starts==5:
		return id>WaveVisual.ROUND_FOUR_MAX_ID and id<=WaveVisual.ROUND_FIVE_MAX_ID
	if wave_visual_starts==4:
		return id>WaveVisual.ROUND_THREE_MAX_ID and id<=WaveVisual.ROUND_FOUR_MAX_ID
	if wave_visual_starts==3:
		return id>WaveVisual.MAX_ACTOR_ID and id<=WaveVisual.ROUND_THREE_MAX_ID
	if wave_visual_starts==2:
		return id>WaveVisual.ROUND_ONE_TOTAL and id<=WaveVisual.MAX_ACTOR_ID
	return id>0 and id<=WaveVisual.ROUND_ONE_TOTAL

func _combat_id_ceiling()->int:
	if wave_visual_starts==5:
		return WaveVisual.ROUND_FIVE_MAX_ID
	if wave_visual_starts==4:
		return WaveVisual.ROUND_FOUR_MAX_ID
	return WaveVisual.ROUND_THREE_MAX_ID if wave_visual_starts==3 else (WaveVisual.MAX_ACTOR_ID if wave_visual_starts==2 else WaveVisual.ROUND_ONE_TOTAL)

func handgun_round_active()->bool:
	return rehearse_shot and (wave_visual_starts==1 or (rehearse_wave_two_shot and wave_visual_starts==2) or (rehearse_wave_three_combat and wave_visual_starts==3) or (rehearse_wave_four_combat and wave_visual_starts==4) or (rehearse_wave_five_combat and wave_visual_starts==5))

func submit_wave_shot()->void:
	if wave_threat_held or not handgun_round_active() or not confirmed or load_epoch<=0 or session.phase!="prep" or wave_shot_private.is_empty():
		return
	wave_shot_sequence+=1
	if role=="host":
		_accept_wave_shot(local_id,wave_shot_sequence)
	elif peer!=null:
		rpc_id(HOST_ID,"_shot_intent",load_epoch,wave_shot_sequence)

@rpc("any_peer","call_remote","reliable")
func _shot_intent(epoch:int,sequence:int)->void:
	if role!="host" or not handgun_round_active() or api==null or epoch!=load_epoch or session.phase!="prep":
		return
	var id:=api.get_remote_sender_id()
	if id>HOST_ID:
		_accept_wave_shot(id,sequence)

func _accept_wave_shot(id:int,sequence:int)->void:
	if not handgun_round_active() or wave_threat_held or (rehearse_revive and bool((wave_threat_slots.get(id,{}) as Dictionary).get("down",false))):
		return
	var seat:Dictionary=session.seat_of(id)
	if seat.is_empty() or not seat.loaded or not wave_shot_slots.has(id) or not rehearsal_poses.has(id) or not is_instance_valid(wave_visual_map):
		return
	if wave_visual_starts>=2 and wave_visual_map.wave_queue.is_empty() and wave_visual_map.wave_actors.is_empty():
		return
	var state:Dictionary=wave_shot_slots[id]
	if sequence<=int(state.last_input):
		return
	state.last_input=sequence
	if int(state.clip)<=0 or int(state.get("reload_until",0))>0 or wave_shot_clock<int(state.next_tick):
		return
	var aim:Dictionary=rehearsal_inputs.get(id,{})
	if aim.is_empty() or Time.get_ticks_msec()>int(aim.expires):
		return
	var pose:Dictionary=rehearsal_poses[id]
	state.clip=int(state.clip)-1
	state.accepted=int(state.accepted)+1
	state.next_tick=wave_shot_clock+ceili(WaveShot.CADENCE*float(Engine.physics_ticks_per_second))
	state.last_hit_id=0
	var hit:=WaveShot.resolve(wave_visual_map,pose.position,aim.yaw,aim.pitch)
	var actor:=hit.actor as Node3D
	if int(hit.kind)==2 and is_instance_valid(actor):
		var actor_id:=int(actor.get_meta("wave_visual_id",0))
		var valid_actor_id:=_combat_id_in_current_round(actor_id)
		if valid_actor_id and not wave_visual_retired.has(actor_id):
			var hp:=WaveShot.apply_live_hit(wave_visual_map,actor,wave_visual_starts>=2,wave_visual_starts>=3,wave_visual_starts==5)
			if hp>=0:
				state.last_hit_id=actor_id
				if hp==0:
					wave_visual_retired.append(actor_id)
					state.kills=int(state.kills)+1
					state.balance=int(state.balance)+WaveShot.WALKER_PAYOUT
					if wave_visual_starts==5 and String(actor.get_meta(&"kind",""))=="dog":
						_finish_developer_hound(actor,actor_id)
				_send_wave_visual()
	if int(state.clip)==0:
		_begin_handgun_reload(id)
	_send_private_shot(id)
	_send_shot_effect(hit.from,hit.to,id)

func submit_handgun_reload()->void:
	if not rehearse_reload or not confirmed or not handgun_round_active() or load_epoch<=0 or session.phase!="prep":
		return
	if role=="host":
		if _begin_handgun_reload(local_id):
			_send_private_shot(local_id)
	elif peer!=null:
		rpc_id(HOST_ID,"_handgun_reload_intent",load_epoch)

@rpc("any_peer","call_remote","reliable")
func _handgun_reload_intent(epoch:int)->void:
	if role!="host" or api==null or epoch!=load_epoch or session.phase!="prep":
		return
	var id:=api.get_remote_sender_id()
	if id>HOST_ID and _begin_handgun_reload(id):
		_send_private_shot(id)

func _can_reload(id:int)->bool:
	var seat:Dictionary=session.seat_of(id)
	return not wave_threat_held and not seat.is_empty() and seat.loaded and int((wave_threat_slots.get(id,{}) as Dictionary).get("hp",100))>0

func _begin_handgun_reload(id:int)->bool:
	if not rehearse_reload or not handgun_round_active() or not wave_shot_slots.has(id) or not _can_reload(id):
		return false
	var st:Dictionary=wave_shot_slots[id]
	if int(st.reload_until)>0 or int(st.clip)>=WaveShot.CLIP:
		return false
	st.reload_until=wave_shot_clock+ceili(BASIC_RELOAD.PISTOL_SECONDS*float(Engine.physics_ticks_per_second))
	return true

func _tick_handgun_reload()->void:
	for id:int in wave_shot_slots:
		var st:Dictionary=wave_shot_slots[id]
		if int(st.reload_until)<=0:
			continue
		if not _can_reload(id):
			st.reload_until=0
			if not session.seat_of(id).is_empty():
				_send_private_shot(id)
		elif wave_shot_clock>=int(st.reload_until):
			st.reload_until=0
			st.clip=WaveShot.CLIP
			st.magazine_base=int(st.accepted)
			st.reloads=int(st.reloads)+1
			_send_private_shot(id)

func _cancel_handgun_reloads()->void:
	for id:int in wave_shot_slots:
		var st:Dictionary=wave_shot_slots[id]
		if int(st.reload_until)>0:
			st.reload_until=0
			_send_private_shot(id)

func _send_private_shot(id:int)->void:
	var state:Dictionary=wave_shot_slots[id]
	var receipt:Dictionary={"clip":state.clip,"balance":state.balance,"kills":state.kills,"accepted":state.accepted,"last_hit_id":state.last_hit_id}
	if rehearse_reload or rehearse_next_wave_respawn or rehearse_mercer_gate or rehearse_minimarket_repair or rehearse_wave_five_ammo:
		state.shot_rev=int(state.shot_rev)+1
		receipt.merge({"shot_rev":state.shot_rev,"magazine_base":state.magazine_base,"reloads":state.reloads,"reloading":int(state.reload_until)>0,"reserve":-1 if rehearse_reload else -2})
	if rehearse_wave_five_ammo:
		receipt.max_ammo=int(state.max_ammo)
	if rehearse_minimarket_repair:
		receipt.board_earnings=int(state.board_earnings)
	if rehearse_mercer_gate:
		receipt.gate_spent=int(state.gate_spent)
	if rehearse_next_wave_respawn:
		receipt.respawns=int(state.respawns)
	if id==HOST_ID:
		wave_shot_private=receipt
		wave_shot_private_changed.emit()
	elif api!=null and api.get_peers().has(id):
		rpc_id(id,"_shot_private",load_epoch,receipt)

@rpc("authority","call_remote","reliable")
func _shot_private(epoch:int,receipt:Dictionary)->void:
	if role!="client" or not handgun_round_active() or epoch!=load_epoch or session.phase!="prep":
		return
	for key in ["clip","balance","kills","accepted","last_hit_id"]:
		if not receipt.get(key) is int:
			return
	if rehearse_wave_five_ammo:
		var prior_ammo:=int(wave_shot_private.get("max_ammo",0))
		if not receipt.get("max_ammo") is int or int(receipt.max_ammo)<prior_ammo or int(receipt.max_ammo)>1:
			return
		if int(receipt.max_ammo)>prior_ammo and (wave_visual_starts!=5 or rehearsal_ammo_state!=2 or int(receipt.clip)!=WaveShot.CLIP or int(receipt.accepted)!=int(wave_shot_private.get("accepted",-1)) or int(receipt.balance)!=int(wave_shot_private.get("balance",-1)) or int(receipt.kills)!=int(wave_shot_private.get("kills",-1)) or int(receipt.get("magazine_base",-1))!=int(receipt.accepted)):
			return
	var board_earnings:=0
	if rehearse_minimarket_repair:
		if not receipt.get("board_earnings") is int:
			return
		board_earnings=int(receipt.board_earnings)
		var prior:=int(wave_shot_private.get("board_earnings",0))
		if board_earnings!=prior and board_earnings!=prior+10:
			return
	var gate_spent:=0
	if rehearse_mercer_gate:
		if not receipt.get("gate_spent") is int:
			return
		gate_spent=int(receipt.gate_spent)
		var previous:=int(wave_shot_private.get("gate_spent",0))
		if not gate_spent in [0,MercerGate.PRICE] or gate_spent<previous:
			return
		if gate_spent>previous and (wave_visual_starts!=2 or int(receipt.balance)!=int(wave_shot_private.get("balance",0))-MercerGate.PRICE or int(receipt.kills)!=int(wave_shot_private.get("kills",0)) or int(receipt.accepted)!=int(wave_shot_private.get("accepted",0))):
			return
	if int(receipt.balance)<0 or int(receipt.accepted)<0 or int(receipt.clip)<0 or int(receipt.clip)>WaveShot.CLIP or int(receipt.kills)<0 or int(receipt.balance)!=WaveShot.WALKER_PAYOUT*int(receipt.kills)-gate_spent+board_earnings or int(receipt.last_hit_id)<0 or int(receipt.last_hit_id)>_combat_id_ceiling():
		return
	if rehearse_next_wave_respawn:
		var previous_resets:=int(wave_shot_private.get("respawns",0))
		if not receipt.get("respawns") is int or int(receipt.respawns)<previous_resets or int(receipt.respawns)>1:
			return
		if int(receipt.respawns)>previous_resets and (wave_visual_starts!=2 or not bool(wave_threat_private.get("eliminated",false)) or int(receipt.clip)!=WaveShot.CLIP or int(receipt.accepted)!=int(wave_shot_private.get("accepted",-1)) or int(receipt.balance)!=int(wave_shot_private.get("balance",-1)) or int(receipt.kills)!=int(wave_shot_private.get("kills",-1)) or int(receipt.get("magazine_base",-1))!=int(receipt.accepted) or int(receipt.get("reloads",-1))!=int(wave_shot_private.get("reloads",0))):
			return
	if rehearse_reload or rehearse_next_wave_respawn or rehearse_mercer_gate or rehearse_minimarket_repair or rehearse_wave_five_ammo:
		for key in ["shot_rev","magazine_base","reloads","reserve"]:
			if not receipt.get(key) is int:
				return
		if not receipt.get("reloading") is bool or int(receipt.reserve)!=(-1 if rehearse_reload else -2) or int(receipt.shot_rev)<=int(wave_shot_private.get("shot_rev",-1)) or int(receipt.accepted)<int(wave_shot_private.get("accepted",0)) or int(receipt.magazine_base)<int(wave_shot_private.get("magazine_base",0)) or int(receipt.reloads)<int(wave_shot_private.get("reloads",0)) or int(receipt.clip)!=WaveShot.CLIP-int(receipt.accepted)+int(receipt.magazine_base) or (bool(receipt.reloading) and int(receipt.clip)>=WaveShot.CLIP):
			return
	elif int(receipt.accepted)<=int(wave_shot_private.get("accepted",-1)) or int(receipt.clip)!=WaveShot.CLIP-int(receipt.accepted):
		return
	wave_shot_private=receipt.duplicate()
	wave_shot_private_changed.emit()

func _step_repair_window_actor(actor:Node3D,dt:float)->void:
	var window:Node3D=wave_visual_map.repair_window
	if wave_visual_starts==1 and is_instance_valid(window) and actor==window.owner_actor:
		if window.step(actor,dt):
			return
	if threat_round_active():
		_step_walker_contact(actor,dt)

func can_target_minimarket_repair(id:int)->bool:
	if not rehearse_minimarket_repair or wave_visual_starts!=1 or wave_threat_held or not is_instance_valid(wave_visual_map) or not rehearsal_poses.has(id):
		return false
	var window:Node3D=wave_visual_map.repair_window
	var position:Vector3=rehearsal_poses[id].position
	if not is_instance_valid(window) or position.z>=WindowRuntime.CENTER.z or position.distance_to(WindowRuntime.CENTER)>=1.85:
		return false
	for other:int in rehearsal_poses:
		var pose:Dictionary=rehearsal_poses[other]
		if other!=id and String(pose.get("stance","alive"))=="down" and WaveRevive.valid_pair(wave_visual_map,position,pose.position):
			return false
	return true

func submit_minimarket_repair()->void:
	if not confirmed or not can_target_minimarket_repair(local_id):
		return
	if role=="host":
		_accept_minimarket_repair(local_id)
	elif peer!=null:
		rpc_id(HOST_ID,"_minimarket_repair_intent",load_epoch)

@rpc("any_peer","call_remote","reliable")
func _minimarket_repair_intent(epoch:int)->void:
	if role=="host" and api!=null and epoch==load_epoch and session.phase=="prep":
		_accept_minimarket_repair(api.get_remote_sender_id())

func _accept_minimarket_repair(id:int)->void:
	if not can_target_minimarket_repair(id) or not wave_shot_slots.has(id) or int((wave_threat_slots.get(id,{}) as Dictionary).get("hp",100))<=0:
		return
	var seat:Dictionary=session.seat_of(id)
	var window:Node3D=wave_visual_map.repair_window
	if seat.is_empty() or not seat.loaded or window.busy or window.crossing or window.boards>=window.MAX_BOARDS:
		return
	window.busy=true
	window_repair_owner=id
	window_repair_age=0.0
	_send_window_state(true)

func _advance_minimarket_repair(dt:float)->void:
	var window:Node3D=wave_visual_map.repair_window
	if not is_instance_valid(window):
		return
	# The ordinary authored lease may have belonged to a just-killed walker.
	if window.crossing and (not is_instance_valid(window.owner_actor) or not wave_visual_map.wave_actors.has(window.owner_actor)):
		window.set_crossing(false)
	if window.revision!=window_sent_revision:
		_send_window_state(false)
	if window_repair_owner==0:
		return
	var old:=window_repair_age
	window_repair_age+=dt
	window.paint_developer_repair(window_repair_age,old)
	if window_repair_age<REPAIR_TIME:
		return
	var id:=window_repair_owner
	window_repair_owner=0
	window_repair_age=-1.0
	window.busy=false
	if not window.crossing and not session.seat_of(id).is_empty() and int((wave_threat_slots.get(id,{}) as Dictionary).get("hp",100))>0 and window.boards<window.MAX_BOARDS:
		window.set_developer_board_state(window.boards+1,window.revision+1)
		wave_shot_slots[id].balance=int(wave_shot_slots[id].balance)+10
		wave_shot_slots[id].board_earnings=int(wave_shot_slots[id].board_earnings)+10
		_send_private_shot(id)
	else:
		window.set_developer_board_state(window.boards,window.revision)
	_send_window_state(false)

func _send_window_state(animating:bool)->void:
	var window:Node3D=wave_visual_map.repair_window
	window_sent_revision=window.revision
	for seat:Dictionary in session.seats:
		var id:=int(seat.peer)
		if id!=HOST_ID and api!=null and api.get_peers().has(id):
			rpc_id(id,"_window_state",load_epoch,int(window.boards),int(window.revision),animating)

@rpc("authority","call_remote","reliable")
func _window_state(epoch:int,count:int,rev:int,animating:bool)->void:
	if role!="client" or not rehearse_minimarket_repair or epoch!=load_epoch or not is_instance_valid(wave_visual_map):
		return
	var window:Node3D=wave_visual_map.repair_window
	if not is_instance_valid(window) or count<0 or count>window.MAX_BOARDS or rev<window.revision:
		return
	if animating:
		if rev!=window.revision or count!=window.boards or window_repair_age>=0.0:
			return
		window_repair_age=0.0
	else:
		# Finish outstanding visual cues only for a committed extra board.
		if window_repair_age>=0.0 and count>window.boards and rev>window.revision:
			window.paint_developer_repair(REPAIR_TIME,window_repair_age)
		window_repair_age=-1.0
		window.set_developer_board_state(count,rev)

func step_minimarket_repair_presentation(dt:float)->void:
	if role!="client" or window_repair_age<0.0 or not is_instance_valid(wave_visual_map):
		return
	var old:=window_repair_age
	window_repair_age=minf(REPAIR_TIME,old+dt)
	wave_visual_map.repair_window.paint_developer_repair(window_repair_age,old)

func near_closed_mercer_gate(position:Vector3)->bool:
	return rehearse_mercer_gate and wave_visual_starts==2 and not rehearsal_gate_open and position.z<MercerGate.WALL_Z and position.distance_to(MercerGate.CENTER)<2.1 and absf(position.x-MercerGate.CENTER.x)<1.0

func submit_mercer_purchase()->void:
	if not rehearse_mercer_gate or not confirmed or wave_visual_starts!=2 or session.phase!="prep":
		return
	if role=="host":
		_accept_mercer_purchase(local_id)
	elif peer!=null:
		rpc_id(HOST_ID,"_mercer_purchase",load_epoch)

@rpc("any_peer","call_remote","reliable")
func _mercer_purchase(epoch:int)->void:
	if role!="host" or api==null or epoch!=load_epoch or session.phase!="prep":
		return
	var id:=api.get_remote_sender_id()
	if id>HOST_ID:
		_accept_mercer_purchase(id)

func _accept_mercer_purchase(id:int)->void:
	if not rehearse_mercer_gate or wave_visual_starts!=2 or wave_threat_held or rehearsal_gate_open or not is_instance_valid(wave_visual_map) or not rehearsal_poses.has(id) or not wave_shot_slots.has(id):
		return
	var seat:Dictionary=session.seat_of(id)
	if seat.is_empty() or not seat.loaded or int((wave_threat_slots.get(id,{}) as Dictionary).get("hp",0))<=0:
		return
	var position:Vector3=rehearsal_poses[id].position
	var wallet:Dictionary=wave_shot_slots[id]
	var gate:Node3D=wave_visual_map.paid_gate
	# Side and range are derived from admitted, collision-constrained host poses.
	if not near_closed_mercer_gate(position) or int(wallet.balance)<MercerGate.PRICE or not is_instance_valid(gate) or not gate.open_developer_replica():
		return
	rehearsal_gate_open=true
	wallet.balance=int(wallet.balance)-MercerGate.PRICE
	wallet.gate_spent=MercerGate.PRICE
	_send_private_shot(id)
	for member:Dictionary in session.seats:
		var remote:=int(member.peer)
		if remote!=HOST_ID and api!=null and api.get_peers().has(remote):
			rpc_id(remote,"_mercer_opened",load_epoch)

@rpc("authority","call_remote","reliable")
func _mercer_opened(epoch:int)->void:
	if role!="client" or epoch!=load_epoch or session.phase!="prep" or wave_visual_starts!=2 or not rehearse_mercer_gate or rehearsal_gate_open or not is_instance_valid(wave_visual_map):
		return
	var gate:Node3D=wave_visual_map.paid_gate
	if is_instance_valid(gate) and gate.open_developer_replica():
		rehearsal_gate_open=true

func _send_shot_effect(origin:Vector3,finish:Vector3,id:int)->void:
	wave_shot_effect_seq+=1
	for seat:Dictionary in session.seats:
		var peer_id:=int(seat.peer)
		if peer_id!=HOST_ID and api!=null and api.get_peers().has(peer_id):
			rpc_id(peer_id,"_shot_effect",load_epoch,wave_shot_effect_seq,origin,finish,id)
	wave_shot_effect.emit(origin,finish,id)

@rpc("authority","call_remote","reliable")
func _shot_effect(epoch:int,sequence:int,origin:Vector3,finish:Vector3,id:int)->void:
	if role!="client" or not handgun_round_active() or epoch!=load_epoch or sequence<=wave_shot_effect_seen or session.seat_of(id).is_empty() or not origin.is_finite() or not finish.is_finite() or origin.distance_to(finish)>WaveShot.RANGE+0.02:
		return
	wave_shot_effect_seen=sequence
	wave_shot_effect.emit(origin,finish,id)

func threat_round_active()->bool:
	return rehearse_threat and (wave_visual_starts==1 or (wave_visual_starts==2 and rehearse_wave_two_threat) or (wave_visual_starts==3 and rehearse_wave_three_combat) or (wave_visual_starts==4 and rehearse_wave_four_combat) or (wave_visual_starts==5 and rehearse_wave_five_combat))

func _step_walker_contact(actor:Node3D,dt:float)->void:
	if not threat_round_active() or wave_threat_held or not is_instance_valid(wave_visual_map):
		return
	var id:=WaveThreat.step(wave_visual_map,actor,dt,rehearsal_poses,wave_threat_slots,wave_visual_starts>=2,wave_visual_starts>=3,wave_visual_starts==5)
	if id<=0 or not wave_threat_slots.has(id):
		return
	var source:=int(actor.get_meta(&"wave_visual_id",0))
	var kind:=String(actor.get_meta(&"kind",""))
	var damage:=WaveThreat.RUNNER_DAMAGE if kind in ["runner","dog"] else (WaveThreat.BRUTE_DAMAGE if kind=="brute" else WaveThreat.DAMAGE)
	_apply_developer_contact(id,source,actor.position,damage)

func _finish_developer_hound(actor:Node3D,source:int)->void:
	if actor.has_meta(&"dev_death_blast_committed") or not wave_visual_retired.has(source):
		return
	actor.set_meta(&"dev_death_blast_committed",true)
	WaveVisual.DogVisual.defeat(wave_visual_map,actor)
	for id:int in wave_threat_slots:
		var point:Vector3=rehearsal_poses[id].position
		if point.distance_to(actor.position)<=D1Dogs.BLAST_RADIUS and WaveThreat.contact_clear(wave_visual_map,actor.position,point):
			_apply_developer_contact(id,source,actor.position,2)
	if wave_visual_map.wave_queue.is_empty() and wave_visual_map.wave_actors.is_empty():
		if rehearse_wave_five_ammo and not wave_threat_held and rehearsal_ammo_state==0 and wave_visual_retired.size()==WaveVisual.ROUND_FIVE_MAX_ID:
			var landing:Vector3=wave_visual_map._d1_ammo_landing(actor.position)
			if wave_visual_map.spawn_ammo_drop(landing,true):
				rehearsal_ammo_crate=wave_visual_map.ammo_drops.back()
				rehearsal_ammo_source=source
				rehearsal_ammo_state=1
				_publish_developer_ammo(1,landing)
		wave_visual_map.dog_round.finish()

func _publish_developer_ammo(state:int,landing:=Vector3.ZERO)->void:
	for seat:Dictionary in session.seats:
		var id:=int(seat.peer)
		if id!=HOST_ID and api!=null and api.get_peers().has(id):
			rpc_id(id,"_developer_ammo_state",load_epoch,rehearsal_ammo_source,state,landing)

@rpc("authority","call_remote","reliable")
func _developer_ammo_state(epoch:int,source:int,state:int,landing:Vector3)->void:
	if role!="client" or epoch!=load_epoch or session.phase!="prep" or wave_visual_starts!=5 or not rehearse_wave_five_ammo or not _combat_id_in_current_round(source) or not is_instance_valid(wave_visual_map):
		return
	if state==1 and rehearsal_ammo_state==0 and landing.is_finite() and absf(landing.x)<=24.0 and absf(landing.y)<0.01 and landing.z>=-8.0 and landing.z<=81.0:
		rehearsal_ammo_crate=wave_visual_map.build_developer_ammo_replica(landing)
		rehearsal_ammo_source=source
		rehearsal_ammo_state=1
	elif source==rehearsal_ammo_source and rehearsal_ammo_state==1 and state in [2,3]:
		_remove_developer_ammo(state)

func _remove_developer_ammo(state:int)->void:
	rehearsal_ammo_state=state
	if is_instance_valid(rehearsal_ammo_crate):
		wave_visual_map.ammo_drops.erase(rehearsal_ammo_crate)
		rehearsal_ammo_crate.queue_free()
	rehearsal_ammo_crate=null

func _advance_developer_ammo(dt:float)->void:
	if not is_instance_valid(rehearsal_ammo_crate):
		return
	_step_ammo_visual(dt)
	if rehearsal_ammo_age>=wave_visual_map.AMMO_PICKUP_SECONDS or wave_threat_held:
		_remove_developer_ammo(3)
		_publish_developer_ammo(3)
		return
	for id:int in rehearsal_poses:
		var seat:Dictionary=session.seat_of(id)
		if seat.is_empty() or not seat.loaded or int((wave_threat_slots.get(id,{}) as Dictionary).get("hp",0))<=0:
			continue
		var point:Vector3=rehearsal_poses[id].position
		var crate:Vector3=rehearsal_ammo_crate.position
		if point.distance_to(crate)>1.16 or int(wave_visual_map.nearest_contact(Vector3(point.x,crate.y,point.z),crate,true).kind)!=0:
			continue
		_remove_developer_ammo(2)
		_publish_developer_ammo(2)
		for member:Dictionary in session.seats:
			var owner:=int(member.peer)
			if not member.loaded or not wave_shot_slots.has(owner):
				continue
			var wallet:Dictionary=wave_shot_slots[owner]
			wallet.clip=WaveShot.CLIP
			wallet.magazine_base=int(wallet.accepted)
			wallet.reload_until=0
			wallet.max_ammo=1
			_send_private_shot(owner)
		return

func _step_ammo_visual(dt:float)->void:
	if rehearsal_ammo_state!=1 or not is_instance_valid(rehearsal_ammo_crate):
		return
	rehearsal_ammo_age+=clampf(dt,0.0,0.05)
	rehearsal_ammo_crate.rotation.y+=1.6*dt
	rehearsal_ammo_crate.position.y=0.43+sin(rehearsal_ammo_age*3.2)*0.075
	var remaining:float=wave_visual_map.AMMO_PICKUP_SECONDS-rehearsal_ammo_age
	if remaining<10.0:
		var glow:=rehearsal_ammo_crate.get_meta(&"ammo_glow",null) as StandardMaterial3D
		if glow!=null:
			var blip:float=10.0-remaining if remaining>5.0 else (5.0-remaining)*3.0
			glow.emission_energy_multiplier=(0.30+0.46*(0.5+0.5*cos(TAU*blip)))*1.55

func _apply_developer_contact(id:int,source:int,origin:Vector3,damage:int)->void:
	if not _combat_id_in_current_round(source) or not wave_threat_slots.has(id) or not rehearsal_poses.has(id):
		return
	var state:Dictionary=wave_threat_slots[id]
	if int(state.hp)<=0:
		return
	var victim:Vector3=rehearsal_poses[id].position
	var direction:=victim-origin
	direction.y=0.0
	state.hp=maxi(0,int(state.hp)-damage)
	state.hits=int(state.hits)+1
	state.source_id=source
	state.direction=direction.normalized()
	state.down=int(state.hp)==0
	if rehearse_revive:
		state.rev=int(state.rev)+1
		if bool(state.down):
			state.down_tick=wave_shot_clock
			rehearsal_poses[id].stance="down"
	_send_private_threat(id)
	if bool(state.down):
		if rehearse_revive:
			var all_down:=true
			for player:Dictionary in wave_threat_slots.values():
				if int(player.hp)>0:
					all_down=false
			if all_down:
				_hold_walker_rehearsal()
		else:
			_hold_walker_rehearsal()

func _hold_walker_rehearsal()->void:
	wave_threat_held=true
	_clear_revive()
	for zombie:Node3D in wave_visual_map.wave_actors:
		if is_instance_valid(zombie):
			AttackTimeline.cancel(zombie)
			zombie.set_meta(&"wave_threat_stride",0.0)
	if rehearse_revive:
		_send_poses() # Publish the final downed stance even though movement freezes.
	_send_wave_visual()

func _advance_revive()->void:
	if not is_instance_valid(wave_visual_map) or wave_threat_slots.size()!=Rules.MIN_PLAYERS:
		return
	var hz:=Engine.physics_ticks_per_second
	for id:int in wave_threat_slots:
		var patient:Dictionary=wave_threat_slots[id]
		if bool(patient.down) and not bool(patient.eliminated) and wave_shot_clock-int(patient.down_tick)>=WaveRevive.BLEED_SECONDS*hz:
			patient.eliminated=true
			patient.rev=int(patient.rev)+1
			rehearsal_poses[id].stance="out"
			if rehearse_next_wave_respawn:
				_neutralize_respawn_controls(id)
			_send_private_threat(id)
	var updated:=WaveRevive.advance(wave_visual_map,wave_revive_active,rehearsal_poses,wave_threat_slots,rehearsal_inputs,Time.get_ticks_msec(),hz)
	if updated.is_empty():
		_clear_revive()
		return
	var rescuer:=int(updated.rescuer)
	var target:=int(updated.target)
	var previous_rescuer:=int(wave_revive_active.get("rescuer",0))
	if previous_rescuer!=0 and previous_rescuer!=rescuer:
		_clear_revive()
	wave_revive_active=updated
	if bool(updated.complete):
		var patient:Dictionary=wave_threat_slots[target]
		patient.hp=WaveRevive.RESTORED_HP
		patient.down=false
		patient.down_tick=0
		patient.rev=int(patient.rev)+1
		patient.revives=int(patient.revives)+1
		rehearsal_poses[target].stance="alive"
		_send_private_threat(target)
		_clear_revive()
	elif int(updated.steps)==1 or int(updated.steps)%maxi(1,ceili(float(hz)/12.0))==0:
		_send_revive_progress(rescuer,true,float(updated.fraction))

func _clear_revive()->void:
	var previous:=int(wave_revive_active.get("rescuer",0))
	wave_revive_active.clear()
	if previous>0:
		_send_revive_progress(previous,false,0.0)

func _send_revive_progress(id:int,active:bool,fraction:float)->void:
	wave_revive_receipt_seq+=1
	if id==HOST_ID:
		wave_revive_receipt={"active":active,"fraction":fraction}
		wave_revive_progress_changed.emit()
	elif api!=null and api.get_peers().has(id):
		rpc_id(id,"_revive_progress",load_epoch,wave_revive_receipt_seq,active,fraction)

@rpc("authority","call_remote","reliable")
func _revive_progress(epoch:int,sequence:int,active:bool,fraction:float)->void:
	if role!="client" or not rehearse_revive or epoch!=load_epoch or sequence<=wave_revive_receipt_seen or not is_finite(fraction) or fraction<0.0 or fraction>1.0 or (not active and fraction!=0.0):
		return
	wave_revive_receipt_seen=sequence
	wave_revive_receipt={"active":active,"fraction":fraction}
	wave_revive_progress_changed.emit()

func _send_private_threat(id:int)->void:
	var state:Dictionary=wave_threat_slots[id].duplicate()
	state.erase("down_tick")
	if id==HOST_ID:
		wave_threat_private=state
		wave_threat_private_changed.emit()
	elif api!=null and api.get_peers().has(id):
		rpc_id(id,"_threat_private",load_epoch,state)

@rpc("authority","call_remote","reliable")
func _threat_private(epoch:int,state:Dictionary)->void:
	if role!="client" or not threat_round_active() or epoch!=load_epoch or session.phase!="prep":
		return
	for key in ["hp","hits","source_id"]:
		if not state.get(key) is int:
			return
	var direction:Variant=state.get("direction")
	if not state.get("down") is bool or not direction is Vector3 or not direction.is_finite() or absf(direction.y)>0.001 or direction.length_squared()>1.001:
		return
	if int(state.hits)<0 or bool(state.down)!=(int(state.hp)==0) or int(state.source_id)<0 or int(state.source_id)>_combat_id_ceiling() or (int(state.hits)>0 and int(state.source_id)==0):
		return
	if wave_visual_starts>=2 and int(state.hits)>int(wave_threat_private.get("hits",0)) and not _combat_id_in_current_round(int(state.source_id)):
		return
	if rehearse_revive:
		if not state.get("rev") is int or not state.get("revives") is int or not state.get("eliminated") is bool or int(state.rev)<=int(wave_threat_private.get("rev",-1)) or int(state.revives)<int(wave_threat_private.get("revives",0)) or int(state.hits)<int(wave_threat_private.get("hits",0)) or int(state.hp)<0 or int(state.hp)>100 or (state.eliminated and not state.down):
			return
	elif int(state.hits)<=int(wave_threat_private.get("hits",-1)) or int(state.hits)>ceili(100.0/float(WaveThreat.DAMAGE)) or int(state.hp)!=maxi(0,100-WaveThreat.DAMAGE*int(state.hits)):
		return
	if rehearse_next_wave_respawn:
		var previous_resets:=int(wave_threat_private.get("respawns",0))
		if not state.get("respawns") is int or not state.get("respawn_round") is int or int(state.respawns)<previous_resets or int(state.respawns)>1 or int(state.respawn_round)!=(WaveVisual.ROUND_TWO if int(state.respawns)==1 else 0):
			return
		if int(state.respawns)>previous_resets and (wave_visual_starts!=2 or not bool(wave_threat_private.get("eliminated",false)) or bool(state.eliminated) or bool(state.down) or int(state.hp)!=100 or int(state.hits)!=int(wave_threat_private.get("hits",-1)) or int(state.revives)!=int(wave_threat_private.get("revives",-1)) or int(wave_shot_private.get("respawns",0))!=int(state.respawns)):
			return
		if int(state.respawns)==previous_resets and bool(wave_threat_private.get("eliminated",false)) and not bool(state.eliminated):
			return
	wave_threat_private=state.duplicate()
	wave_threat_private_changed.emit()

func stop()->void:
	set_process(false)
	rehearsal_gate_open=false
	wave_threat_slots.clear()
	wave_revive_active.clear()
	wave_revive_receipt.clear()
	wave_threat_private.clear()
	wave_threat_held=false
	wave_threat_last_held=false
	wave_shot_private.clear()
	wave_shot_slots.clear()
	wave_visual_retired.clear()
	wave_visual_last_retired.clear()
	wave_visual_map=null
	wave_visual_rows.clear()
	wave_visual_host_ids.clear()
	wave_visual_round=0
	wave_visual_starts=0
	wave_visual_pending=0
	rehearsal_map=null
	rehearsal_poses.clear()
	rehearsal_inputs.clear()
	rehearsal_start_positions.clear()
	prep_clock_state.clear()
	prep_complete_events=0
	var closing:=peer
	peer=null
	if closing!=null:
		closing.close()
	if api!=null:
		api.multiplayer_peer=null
		api=null
	if is_instance_valid(active_tree) and not scope_path.is_empty():
		active_tree.set_multiplayer(null,scope_path)
	active_tree=null
	scope_path=NodePath()

func _exit_tree()->void:
	stop()
