extends CanvasLayer
## Local map load proof; no playable co-op, copied level, shared map, fake
## avatars, or client acknowledgement before authored D1 is initialized.
signal local_map_ready(epoch:int)
signal load_failed(reason:String)
signal cancel_requested
const DISTRICT:="res://main.tscn"
const FRAME_GATE:=2
const Session:=preload("res://coop/coop_session.gd")
const PeerHero:=preload("res://menu/multiplayer_preview_hero.gd")
const WaveVisual:=preload("res://coop/developer_d1_wave_visual.gd")
const RevivingCircle:=preload("res://coop/developer_reviving_circle.gd")
const DownedVisual:=preload("res://levels/developer_downed_visual.gd")
const DeveloperReloadVisual:=preload("res://levels/developer_reload_visual.gd")
const ReloadPresentation:=preload("res://basic_reload.gd")
const ReviveRule:=preload("res://coop/developer_d1_revive.gd")
const INPUT_SECONDS:=0.035
var rehearsal_active:=false
var wave_visual_active:=false
var wave_visual_transport:Node
var wave_visual_mirrors:Dictionary={}

var prep_clock_state:Dictionary={}
var rehearsal_transport:Node
var remote_rehearsal_avatar:Node3D
var disclaimer:Label
var controls_panel:PanelContainer
var private_shot_label:Label
var max_ammo_seen:=false
var max_ammo_toast_left:=0.0
var developer_reload_button:Button
var mercer_hint:Label
var developer_reload_visual_age:=-1.0
var shot_trace:MeshInstance3D
var shot_trace_left:=0.0
var private_health_label:Label
var revive_touch_id:=-1
var revive_hint:Label
var revive_circle:Control
var local_stance:="alive"
var remote_stance:="alive"
var threat_flinch_events:=0
var threat_flinch_left:=0.0
var threat_flinch_direction:=Vector3.ZERO
var threat_flinch_armed:=false
var threat_body_rest:=Transform3D.IDENTITY


var rehearsal_wait_keys:=true
var rehearsal_look_held:=false
var touch_move_id:=-1
var touch_move_center:=Vector2.ZERO
var touch_motion:=Vector2.ZERO
var input_clock:=0.0
var last_local_draw:=Vector3.INF
var last_remote_draw:=Vector3.INF

var viewport:SubViewport
var map_root:Node3D
var status_label:Label
var cancel_button:Button
var load_epoch:=0
var initialized:=false
var physics_frames:=0
var shutting_down:=false

func setup(epoch:int,character_id:String,preset:int)->void:
	name="DeveloperD1Barrier"
	layer=20
	load_epoch=epoch
	var screen:=Control.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_STOP
	var dark:=ColorRect.new()
	dark.color=Color("#111827")
	screen.add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	viewport=SubViewport.new()
	viewport.name="HeldD1Viewport"
	viewport.size=Vector2i(1170,540)
	viewport.own_world_3d=true
	viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var image:=TextureRect.new()
	image.name="HeldD1View"
	image.texture=viewport.get_texture()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title:=PanelContainer.new()
	controls_panel=title
	screen.add_child(title)
	title.position=Vector2(36,26)
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color("#161c27ef")
	panel.set_content_margin_all(12)
	title.add_theme_stylebox_override("panel",panel)
	var labels:=VBoxContainer.new()
	title.add_child(labels)
	status_label=Label.new()
	status_label.name="MapLoadStatus"
	status_label.add_theme_font_size_override("font_size",23)
	labels.add_child(status_label)
	disclaimer=Label.new()
	disclaimer.text="Developer loopback only. Separate local maps. No gameplay."
	labels.add_child(disclaimer)
	cancel_button=Button.new()
	cancel_button.name="CancelMapLoadButton"
	cancel_button.text="BACK TO TITLE"
	cancel_button.custom_minimum_size=Vector2(238,52)
	cancel_button.add_theme_font_size_override("font_size",20)
	labels.add_child(cancel_button)
	cancel_button.pressed.connect(func()->void: cancel_requested.emit())
	cancel_button.grab_focus()
	status_label.text="INITIALIZING DISTRICT  ·  0/2 LOADED"
	_load.call_deferred(character_id,preset)

func update_status(loaded:int,total:int,both_confirmed:bool)->void:
	if not is_instance_valid(status_label):
		return
	if wave_visual_active:
		_render_wave_visual()
	elif not prep_clock_state.is_empty():
		_render_prep_clock()
	elif rehearsal_active:
		status_label.text="MOVEMENT REHEARSAL  ·  COMBAT OFF"
	elif both_confirmed:
		status_label.text="MAP READY  ·  %d/%d LOADED  ·  GAMEPLAY OFF"%[loaded,total]
	elif initialized:
		status_label.text="STANDBY  ·  %d/%d LOADED"%[loaded,total]
	else:
		status_label.text="INITIALIZING DISTRICT  ·  %d/%d LOADED"%[loaded,total]

func apply_prep_clock(snapshot:Dictionary)->void:
	if snapshot.is_empty() or int(snapshot.get("epoch",-1))!=load_epoch:
		return
	prep_clock_state=snapshot.duplicate()
	_render_prep_clock()

func _render_prep_clock()->void:
	if not is_instance_valid(status_label) or prep_clock_state.is_empty() or wave_visual_active:
		return
	if bool(prep_clock_state.complete):
		status_label.text="PREP COMPLETE  ·  COMBAT OFF"
	else:
		var remaining:=ceili(float(prep_clock_state.ticks)/float(prep_clock_state.hz))
		status_label.text="DEV PREP  %d:%02d  ·  COMBAT OFF"%[floori(float(remaining)/60.0),remaining%60]

func _active()->bool:
	return not shutting_down and is_inside_tree() and is_instance_valid(viewport)

func _load(character_id:String,preset:int)->void:
	if not _active():
		return
	var demand:=ResourceLoader.load_threaded_request(DISTRICT,"PackedScene",true)
	if demand!=OK and demand!=ERR_BUSY:
		load_failed.emit("District resource could not start.")
		return
	while _active() and ResourceLoader.load_threaded_get_status(DISTRICT)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if not _active():
		return
	if ResourceLoader.load_threaded_get_status(DISTRICT)!=ResourceLoader.THREAD_LOAD_LOADED:
		load_failed.emit("District resource did not initialize.")
		return
	var packed:=ResourceLoader.load_threaded_get(DISTRICT) as PackedScene
	if packed==null:
		load_failed.emit("District scene could not load.")
		return
	var map:=packed.instantiate() as Node3D
	if map==null or not map.configure_developer_entry(character_id,preset):
		if map!=null:
			map.free()
		load_failed.emit("District entry profile could not be prepared.")
		return
	map_root=map
	viewport.add_child(map_root)
	for frame in FRAME_GATE:
		await get_tree().physics_frame
		if not _active() or not is_instance_valid(map_root):
			return
		physics_frames+=1
	await get_tree().process_frame
	if not _active() or not is_instance_valid(map_root):
		return
	if not _verify_map(character_id,preset):
		printerr("DEV LOOPBACK D1 readiness check failed (scene/camera/HUD/physics/held-state).")
		load_failed.emit("District did not meet the held-map readiness check.")
		return
	initialized=true
	local_map_ready.emit(load_epoch)

func _verify_map(character_id:String,preset:int)->bool:
	var g:=map_root
	if g.scene_file_path!=DISTRICT or not g.dev_entry_built or g.process_mode!=Node.PROCESS_MODE_DISABLED or g.district!=1:
		return false
	if not is_instance_valid(g.player) or not is_instance_valid(g.camera) or not is_instance_valid(g.mobile_combat_hud) or not is_instance_valid(g.ui):
		return false
	if g.get_world_3d()!=viewport.find_world_3d() or not g.get_world_3d().space.is_valid() or not g.camera.current or g.map_boxes.size()<100:
		return false
	var closed:Vector3=g.constrain_move(Vector3(3.9,0,8.5),Vector3(3.9,0,9.5))
	return physics_frames>=FRAME_GATE and closed.z<9.03 and g.tick==0.0 and g.money==0 and g.wave_actors.is_empty() and g.wave_queue.is_empty() and g.player.get_meta(&"lobby_character_id","")==character_id and g.player.get_meta(&"lobby_preset_id",-1)==preset

func enable_rehearsal(transport:Node)->void:
	if not initialized or shutting_down or not is_instance_valid(transport) or not transport.rehearse_move or transport.session.phase!="prep":
		return
	if rehearsal_transport==null:
		rehearsal_transport=transport
		transport.rehearsal_poses_changed.connect(_receive_rehearsal)
		transport.attach_rehearsal_map(map_root,load_epoch)
	_receive_rehearsal()

func _receive_rehearsal()->void:
	if not _active() or not is_instance_valid(rehearsal_transport):
		return
	var transport:=rehearsal_transport
	var poses:Dictionary=transport.rehearsal_poses
	if poses.size()!=Session.MIN_PLAYERS or not poses.has(transport.local_id):
		return
	var local:Dictionary=poses[transport.local_id]
	var previous_local:=local_stance
	map_root.player.position=local.position
	local_stance=String(local.get("stance","alive"))
	if transport.rehearse_next_wave_respawn:
		map_root.player.visible=local_stance!="out"
		if previous_local=="out" and local_stance=="alive":
			last_local_draw=local.position
			rehearsal_wait_keys=true
			threat_flinch_armed=false
			developer_reload_visual_age=-1.0
	if not rehearsal_active:
		rehearsal_active=true
		last_local_draw=local.position
		disclaimer.text="Developer loopback only. WASD to move; hold right mouse to look. No combat or economy."
		for item in map_root.player.find_children("*","Node3D",true,false):
			if item.get_meta("held_item",false):
				item.hide()
		for seat:Dictionary in transport.session.seats:
			if int(seat.peer)==transport.local_id:
				continue
			remote_rehearsal_avatar=PeerHero.new()
			map_root.add_child(remote_rehearsal_avatar)
			remote_rehearsal_avatar.name="ConfirmedD1PeerAvatar"
			remote_rehearsal_avatar.apply_look(Session.CHARACTERS.find(String(seat.character)),int(seat.preset))
			break
		update_status(2,2,true)
	for seat:Dictionary in transport.session.seats:
		var id:=int(seat.peer)
		if id!=transport.local_id and poses.has(id) and is_instance_valid(remote_rehearsal_avatar):
			var remote:Dictionary=poses[id]
			remote_rehearsal_avatar.position=remote.position
			var previous_remote:=remote_stance
			remote_stance=String(remote.get("stance","alive"))
			if transport.rehearse_next_wave_respawn:
				remote_rehearsal_avatar.visible=remote_stance!="out"
				if previous_remote=="out" and remote_stance=="alive":
					last_remote_draw=remote.position
			remote_rehearsal_avatar.rotation.y=remote.yaw
			if not last_remote_draw.is_finite():
				last_remote_draw=remote.position
	_sync_reload_button()

func enable_wave_visual(transport:Node)->void:
	if not initialized or shutting_down or not is_instance_valid(transport) or not transport.observe_wave or transport.session.phase!="prep":
		return
	if wave_visual_transport==null:
		wave_visual_transport=transport
		transport.wave_visual_changed.connect(_receive_wave_visual)
		if transport.rehearse_shot:
			transport.wave_shot_private_changed.connect(_receive_shot_private)
			transport.wave_shot_effect.connect(_show_shot_effect)
		if transport.rehearse_threat:
			transport.wave_threat_private_changed.connect(_receive_threat_private)
		if transport.rehearse_revive:
			revive_circle=RevivingCircle.new()
			revive_circle.name="RevivingCircle"
			status_label.get_parent().add_child(revive_circle)
			revive_circle.custom_minimum_size=Vector2(100,100)
			revive_circle.mouse_filter=Control.MOUSE_FILTER_IGNORE
			revive_circle.hide()
			transport.wave_revive_progress_changed.connect(_receive_revive_progress)
		transport.attach_wave_visual_map(map_root,load_epoch)
	_receive_wave_visual()
	_receive_shot_private()
	_receive_threat_private()

func _receive_revive_progress()->void:
	if not is_instance_valid(revive_circle) or not is_instance_valid(wave_visual_transport):
		return
	var receipt:Dictionary=wave_visual_transport.wave_revive_receipt
	revive_circle.show_progress(bool(receipt.get("active",false)),float(receipt.get("fraction",0.0)))

func _receive_wave_visual()->void:
	if not _active() or not is_instance_valid(wave_visual_transport) or not (wave_visual_transport.wave_visual_round in [WaveVisual.ROUND,WaveVisual.ROUND_TWO,WaveVisual.ROUND_THREE,WaveVisual.ROUND_FOUR,WaveVisual.ROUND_FIVE]):
		return
	var transport:=wave_visual_transport
	wave_visual_active=true
	if transport.role=="client" and transport.wave_visual_round==WaveVisual.ROUND_FIVE:
		if map_root.dog_round.alarm_count==0:
			map_root.dog_round.begin(WaveVisual.ROUND_FIVE)
		if transport.rehearse_wave_five_combat and transport.wave_visual_rows.is_empty() and transport.wave_visual_pending==0:
			map_root.dog_round.finish()
	if transport.role=="client":
		var visible:Dictionary={}
		for row:Dictionary in transport.wave_visual_rows:
			var id:=int(row.id)
			visible[id]=true
			var actor:=wave_visual_mirrors.get(id) as Node3D
			if actor==null:
				actor=WaveVisual.build_mirror(map_root,row)
				if actor!=null:
					wave_visual_mirrors[id]=actor
			else:
				WaveVisual.apply_mirror(map_root,actor,row,0.0)
		for id in wave_visual_mirrors.keys():
			if not visible.has(id):
				var actor:Node3D=wave_visual_mirrors[id]
				if transport.rehearse_wave_five_combat and actor.get_meta(&"kind","")=="dog" and id in transport.wave_visual_retired:
					WaveVisual.DogVisual.defeat(map_root,actor)
				actor.hide()
				actor.queue_free()
				wave_visual_mirrors.erase(id)
	_sync_reload_button()
	_render_wave_visual()

func _render_wave_visual()->void:
	if not is_instance_valid(wave_visual_transport) or not is_instance_valid(status_label):
		return
	if wave_visual_transport.wave_visual_round==WaveVisual.ROUND_FIVE:
		var hud:Control=map_root.mobile_combat_hud
		if is_instance_valid(hud):
			hud.update_hud(String(hud.weapon),int(wave_visual_transport.wave_shot_private.get("clip",hud.rounds)),WaveVisual.ROUND_FIVE,wave_visual_transport.wave_visual_rows.size()+wave_visual_transport.wave_visual_pending,String(hud.rarity),true)
		if wave_visual_transport.rehearse_wave_five_combat:
			status_label.text="GAME OVER  ·  BOTH PLAYERS DOWN" if wave_visual_transport.wave_threat_held else "WAVE 5 HOUND COMBAT  ·  LOCAL ONLY"
			disclaimer.text="Hound bites and close death blasts. No Wave 6."
		else:
			status_label.text="WAVE 5 HOUNDS OBSERVATION  ·  LOCAL ONLY"
			disclaimer.text="Authored hounds and fog. Combat off. No Wave 6."
		return
	if wave_visual_transport.wave_visual_round==WaveVisual.ROUND_FOUR:
		var hud:Control=map_root.mobile_combat_hud
		if is_instance_valid(hud):
			hud.update_hud(String(hud.weapon),int(wave_visual_transport.wave_shot_private.get("clip",hud.rounds)),WaveVisual.ROUND_FOUR,wave_visual_transport.wave_visual_rows.size()+wave_visual_transport.wave_visual_pending,String(hud.rarity),true)
		if wave_visual_transport.rehearse_wave_four_combat:
			status_label.text="GAME OVER  ·  BOTH PLAYERS DOWN" if wave_visual_transport.wave_threat_held else "WAVE 4 COMBAT TEST  ·  LOCAL ONLY"
			disclaimer.text="Clear Wave 4 for the hound observation."
		else:
			status_label.text="WAVE 4 OBSERVATION  ·  LOCAL ONLY"
			disclaimer.text="Authored Wave 4 roster. Combat off. No Wave 5."
		return
	if wave_visual_transport.wave_visual_round==WaveVisual.ROUND_THREE:
		var hud:Control=map_root.mobile_combat_hud
		if is_instance_valid(hud):
			hud.update_hud(String(hud.weapon),int(wave_visual_transport.wave_shot_private.get("clip",hud.rounds)),WaveVisual.ROUND_THREE,wave_visual_transport.wave_visual_rows.size()+wave_visual_transport.wave_visual_pending,String(hud.rarity),true)
		if wave_visual_transport.rehearse_wave_three_combat:
			status_label.text="GAME OVER  ·  BOTH PLAYERS DOWN" if wave_visual_transport.wave_threat_held else "WAVE 3 COMBAT TEST  ·  LOCAL ONLY"
			disclaimer.text="Brutes, runners and walkers. No Wave 4."
		else:
			status_label.text="WAVE 3 OBSERVATION  ·  LOCAL ONLY"
			disclaimer.text="Authored Wave 3 roster. Combat off. No Wave 4."
		return
	if wave_visual_transport.wave_visual_round==WaveVisual.ROUND_TWO:
		var hud:Control=map_root.mobile_combat_hud
		if is_instance_valid(hud):
			hud.update_hud(String(hud.weapon),int(wave_visual_transport.wave_shot_private.get("clip",hud.rounds)),WaveVisual.ROUND_TWO,wave_visual_transport.wave_visual_rows.size()+wave_visual_transport.wave_visual_pending,String(hud.rarity),true)
		if wave_visual_transport.rehearse_wave_two_threat:
			status_label.text="GAME OVER  ·  BOTH PLAYERS DOWN" if wave_visual_transport.wave_threat_held else "WAVE 2 CONTACT TEST  ·  LOCAL ONLY"
			disclaimer.text="Walkers and runners can hit. Hold E near your downed teammate. No Wave 3."
		elif wave_visual_transport.rehearse_wave_two_shot:
			status_label.text="WAVE 2 HANDGUN TEST  ·  LOCAL ONLY"
			disclaimer.text="Handgun only. Walkers and runners cannot attack. No Wave 3 or shops."
		else:
			status_label.text="WAVE 2 ENTRY  ·  LOCAL ONLY"
			disclaimer.text="Authored runners and walkers. No Wave 2 combat or shops."
		return
	if wave_visual_transport.rehearse_threat:
		if wave_visual_transport.rehearse_revive:
			if wave_visual_transport.wave_threat_held:
				status_label.text="GAME OVER  ·  BOTH PLAYERS DOWN"
				disclaimer.text="Developer loopback rehearsal ended. No Wave 2."
			else:
				status_label.text="WAVE 1 REVIVE TEST  ·  LOCAL ONLY"
				disclaimer.text="WASD to move or crawl. Hold E near your downed teammate."
		elif wave_visual_transport.wave_threat_held:
			status_label.text="FIRST DOWN  ·  REHEARSAL HELD"
			disclaimer.text="Local test stopped at the first down. No revive, loot, or Wave 2."
		else:
			status_label.text="WAVE 1 CONTACT TEST  ·  %d LIVE  ·  LOCAL ONLY"%wave_visual_transport.wave_visual_rows.size()
			disclaimer.text="WASD, right mouse to look, left click to fire. Walkers can hit. No revive, shops, or Wave 2."
	elif wave_visual_transport.rehearse_shot:
		status_label.text="WAVE 1 HANDGUN TEST  ·  %d LIVE  ·  LOCAL ONLY"%wave_visual_transport.wave_visual_rows.size()
		disclaimer.text="WASD, right mouse to look, left click to fire. Zombies cannot hurt you. No shops, drops, or Wave 2."
	else:
		status_label.text="WAVE 1 OBSERVATION  ·  %d VISIBLE  ·  COMBAT OFF"%wave_visual_transport.wave_visual_rows.size()
		disclaimer.text="Developer loopback only. Host Wave 1 roster and ground entry. No attacks, loot, or round progression."

func _receive_shot_private()->void:
	if not _active() or not is_instance_valid(wave_visual_transport) or not wave_visual_transport.rehearse_shot or not is_instance_valid(controls_panel) or wave_visual_transport.wave_shot_private.is_empty():
		return
	if not is_instance_valid(private_shot_label):
		private_shot_label=Label.new()
		private_shot_label.name="PrivateHandgunReceipt"
		private_shot_label.add_theme_font_size_override("font_size",20)
		status_label.get_parent().add_child(private_shot_label)
		# The prior movement-only mode deliberately hid held-item displays.
		if is_instance_valid(map_root.pistol_mesh):
			map_root.pistol_mesh.show()
	var receipt:Dictionary=wave_visual_transport.wave_shot_private
	private_shot_label.text="HANDGUN %02d  ·  YOUR CASH $%d  ·  KILLS %d"%[int(receipt.clip),int(receipt.balance),int(receipt.kills)]
	if wave_visual_transport.rehearse_wave_five_ammo and int(receipt.get("max_ammo",0))>0 and not max_ammo_seen:
		max_ammo_seen=true
		max_ammo_toast_left=2.15
	if max_ammo_toast_left>0.0:
		private_shot_label.text += "  ·  MAX AMMO"
	if wave_visual_transport.rehearse_reload:
		if bool(receipt.get("reloading",false)):
			if developer_reload_visual_age<0.0:
				developer_reload_visual_age=0.0
		else:
			developer_reload_visual_age=-1.0
		private_shot_label.text+="  ·  RESERVE ∞"
		if bool(receipt.get("reloading",false)):
			private_shot_label.text+="  ·  RELOADING"
		if not is_instance_valid(developer_reload_button):
			developer_reload_button=Button.new()
			developer_reload_button.name="DeveloperReloadButton"
			developer_reload_button.text="Reload"
			developer_reload_button.custom_minimum_size=Vector2(60,60)
			developer_reload_button.size_flags_horizontal=Control.SIZE_SHRINK_END
			developer_reload_button.focus_mode=Control.FOCUS_NONE
			for mode in ["normal","hover","pressed","disabled"]:
				var bg:=StyleBoxFlat.new()
				bg.bg_color=Color("#4b667d") if mode=="hover" else Color("#314655") if mode=="pressed" else Color("#253345")
				bg.set_corner_radius_all(30)
				developer_reload_button.add_theme_stylebox_override(mode,bg)
			status_label.get_parent().add_child(developer_reload_button)
			developer_reload_button.pressed.connect(_request_handgun_reload)
		_sync_reload_button()
	if wave_visual_transport.wave_visual_round==WaveVisual.ROUND_TWO:
		_render_wave_visual()

func _sync_reload_button()->void:
	if not is_instance_valid(developer_reload_button) or not is_instance_valid(wave_visual_transport):
		return
	var receipt:Dictionary=wave_visual_transport.wave_shot_private
	developer_reload_button.visible=wave_visual_transport.handgun_round_active()
	developer_reload_button.disabled=wave_visual_transport.wave_threat_held or local_stance!="alive" or bool(wave_visual_transport.wave_threat_private.get("down",false)) or bool(receipt.get("reloading",false)) or int(receipt.get("clip",12))>=12

func _request_handgun_reload()->void:
	if is_instance_valid(wave_visual_transport) and wave_visual_transport.rehearse_reload and local_stance=="alive":
		wave_visual_transport.submit_handgun_reload()

func _receive_threat_private()->void:
	if not _active() or not is_instance_valid(wave_visual_transport) or not wave_visual_transport.rehearse_threat or not is_instance_valid(controls_panel) or wave_visual_transport.wave_threat_private.is_empty():
		return
	if not is_instance_valid(private_health_label):
		private_health_label=Label.new()
		private_health_label.name="PrivateHealthReceipt"
		private_health_label.add_theme_font_size_override("font_size",20)
		status_label.get_parent().add_child(private_health_label)
	_sync_reload_button()
	var receipt:Dictionary=wave_visual_transport.wave_threat_private
	var caption:="  ·  BLED OUT" if receipt.get("eliminated",false) else ("  ·  DOWN" if receipt.down else "")
	if wave_visual_transport.rehearse_next_wave_respawn and receipt.get("eliminated",false) and not wave_visual_transport.wave_threat_held and wave_visual_transport.wave_visual_starts==1:
		caption+="  ·  WAITING FOR NEXT ROUND"
	private_health_label.text="YOUR HEALTH  %d / 100%s"%[int(receipt.hp),caption]
	if int(receipt.hits)>threat_flinch_events:
		var body:=map_root.player.get_node_or_null("Body") as Node3D
		if body!=null:
			if not threat_flinch_armed:
				threat_body_rest=body.transform
			threat_flinch_armed=true
			threat_flinch_left=0.40
			threat_flinch_direction=map_root.player.global_basis.inverse()*Vector3(receipt.direction)
		threat_flinch_events=int(receipt.hits)

func _step_threat_flinch(dt:float)->void:
	if not threat_flinch_armed:
		return
	var body:=map_root.player.get_node_or_null("Body") as Node3D
	if body==null:
		return
	threat_flinch_left=maxf(0.0,threat_flinch_left-dt)
	var t:=1.0-threat_flinch_left/0.40
	var bend:=smoothstep(0.0,0.22,t)*(1.0-smoothstep(0.22,1.0,t))
	var pose:=threat_body_rest
	pose.origin+=Vector3(threat_flinch_direction.x*0.10,-0.065,threat_flinch_direction.z*0.10)*bend
	pose.basis=pose.basis*Basis.from_euler(Vector3(threat_flinch_direction.z*0.29,0,-threat_flinch_direction.x*0.25)*bend)
	body.transform=pose
	if threat_flinch_left<=0.0:
		threat_flinch_armed=false

func _show_shot_effect(origin:Vector3,finish:Vector3,shooter:int)->void:
	if not _active() or not is_instance_valid(wave_visual_transport) or not wave_visual_transport.rehearse_shot:
		return
	if not is_instance_valid(shot_trace):
		shot_trace=MeshInstance3D.new()
		shot_trace.name="LocalTestShotTrace"
		shot_trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow:=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color=Color("#f5c682")
		shot_trace.material_override=glow
		map_root.add_child(shot_trace)
	var line:=ImmediateMesh.new()
	line.surface_begin(Mesh.PRIMITIVE_LINES)
	line.surface_add_vertex(origin)
	line.surface_add_vertex(finish)
	line.surface_end()
	shot_trace.mesh=line
	shot_trace.show()
	shot_trace_left=0.09
	if shooter==int(wave_visual_transport.local_id):
		map_root.hero_shot_recoil.accept_shot(1.0)

func _process(dt:float)->void:
	if max_ammo_toast_left>0.0:
		max_ammo_toast_left=maxf(0.0,max_ammo_toast_left-dt)
		if max_ammo_toast_left==0.0:
			_receive_shot_private()
	if shot_trace_left>0.0:
		shot_trace_left=maxf(0.0,shot_trace_left-dt)
		if shot_trace_left<=0.0 and is_instance_valid(shot_trace):
			shot_trace.hide()
	if wave_visual_active and _active() and is_instance_valid(wave_visual_transport) and wave_visual_transport.role=="client":
		if wave_visual_transport.rehearse_wave_five_ammo:
			wave_visual_transport._step_ammo_visual(dt)
		if wave_visual_transport.wave_visual_round==WaveVisual.ROUND_FIVE:
			map_root.dog_round.tick(clampf(dt,0.0,0.05))
		for row:Dictionary in wave_visual_transport.wave_visual_rows:
			var mirror:=wave_visual_mirrors.get(int(row.id)) as Node3D
			if mirror!=null:
				WaveVisual.apply_mirror(map_root,mirror,row,clampf(dt,0.0,0.05))
	if not rehearsal_active or not _active() or not is_instance_valid(rehearsal_transport):
		return
	var motion:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	if touch_move_id>=0:
		motion=touch_motion
	if rehearsal_wait_keys:
		if motion.length_squared()<=0.001:
			rehearsal_wait_keys=false
		motion=Vector2.ZERO
	if rehearsal_transport.rehearse_revive:
		if not is_instance_valid(revive_hint):
			revive_hint=Label.new()
			revive_hint.text="HOLD TO REVIVE"
			revive_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
			revive_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			revive_hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			add_child(revive_hint)
		revive_hint.position=get_viewport().get_visible_rect().size-Vector2(190,155)
		revive_hint.size=Vector2(160,72)
		revive_hint.visible=local_stance=="alive" and remote_stance=="down" and is_instance_valid(remote_rehearsal_avatar) and ReviveRule.valid_pair(map_root,map_root.player.position,remote_rehearsal_avatar.position)
		if not revive_hint.visible:
			revive_touch_id=-1
	input_clock+=dt
	if input_clock>=INPUT_SECONDS:
		input_clock=0.0
		rehearsal_transport.submit_rehearsal_input(motion,map_root.yaw,map_root.pitch,(Input.is_physical_key_pressed(KEY_E) or revive_touch_id>=0) and rehearsal_transport.rehearse_revive and not rehearsal_transport.near_closed_mercer_gate(map_root.player.position) and not rehearsal_transport.can_target_minimarket_repair(rehearsal_transport.local_id))
	if rehearsal_transport.rehearse_mercer_gate:
		if not is_instance_valid(mercer_hint):
			mercer_hint=Label.new()
			mercer_hint.name="DeveloperMercerHint"
			status_label.get_parent().add_child(mercer_hint)
		mercer_hint.visible=rehearsal_transport.wave_visual_starts==2 and local_stance=="alive" and not rehearsal_transport.wave_threat_held and rehearsal_transport.near_closed_mercer_gate(map_root.player.position)
		if mercer_hint.visible:
			mercer_hint.text="PRESS E TO OPEN MERCER  ·  $40"
	var safe_dt:=clampf(dt,0.001,0.05)
	if rehearsal_transport.rehearse_minimarket_repair:
		rehearsal_transport.step_minimarket_repair_presentation(safe_dt)
	var here:Vector3=map_root.player.position
	var delta:=here-last_local_draw
	# Authoritative updates are at 20Hz. Unchanged snapshots still settle.
	map_root.step_hero_gait(delta,0.05 if delta.length_squared()>0.00001 else safe_dt,false,0.0)
	if not rehearsal_transport.rehearse_revive or local_stance=="alive":
		_step_threat_flinch(safe_dt)
	else:
		threat_flinch_armed=false
	if rehearsal_transport.rehearse_revive:
		DownedVisual.pose(map_root.player,delta,safe_dt,local_stance!="alive")
	_step_developer_reload_visual(safe_dt)
	_publish_rehearsal_bones(map_root.player)
	last_local_draw=here
	map_root.move_camera(safe_dt)
	if is_instance_valid(remote_rehearsal_avatar):
		var remote_here:=remote_rehearsal_avatar.position
		var remote_delta:=remote_here-last_remote_draw
		remote_rehearsal_avatar.rehearsal_step(remote_delta,safe_dt)
		if rehearsal_transport.rehearse_revive:
			DownedVisual.pose(remote_rehearsal_avatar,remote_delta,safe_dt,remote_stance!="alive")
			_publish_rehearsal_bones(remote_rehearsal_avatar)
		last_remote_draw=remote_here

func _step_developer_reload_visual(dt:float)->void:
	if developer_reload_visual_age<0.0:
		return
	if not is_instance_valid(wave_visual_transport) or not wave_visual_transport.rehearse_reload or not wave_visual_transport.handgun_round_active() or wave_visual_transport.wave_threat_held or local_stance!="alive" or bool(wave_visual_transport.wave_threat_private.get("down",false)) or not bool(wave_visual_transport.wave_shot_private.get("reloading",false)):
		developer_reload_visual_age=-1.0
		return
	developer_reload_visual_age=minf(ReloadPresentation.PISTOL_SECONDS,developer_reload_visual_age+dt)
	if map_root.player.has_meta(DownedVisual.REST) or threat_flinch_armed:
		return
	DeveloperReloadVisual.pose(map_root.player,developer_reload_visual_age/ReloadPresentation.PISTOL_SECONDS)

func _publish_rehearsal_bones(actor:Node3D)->void:
	var rig:=actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig!=null:
		for i in rig.controls.size():
			if is_instance_valid(rig.controls[i]):
				rig.set_bone_pose(i,rig.controls[i].transform)

func _input(event:InputEvent)->void:
	if not rehearsal_active or not _active():
		return
	if rehearsal_transport.rehearse_revive and event is InputEventScreenTouch:
		if event.index==revive_touch_id and (not event.pressed or event.canceled):
			revive_touch_id=-1
			rehearsal_transport.submit_rehearsal_input(touch_motion,map_root.yaw,map_root.pitch,false)
			get_viewport().set_input_as_handled()
			return
		if event.pressed and not event.canceled and revive_touch_id<0 and is_instance_valid(revive_hint) and revive_hint.visible and revive_hint.get_global_rect().has_point(event.position):
			revive_touch_id=event.index
			get_viewport().set_input_as_handled()
			return
		if event.pressed and touch_move_id<0 and event.position.x<get_viewport().get_visible_rect().size.x*0.5 and not controls_panel.get_global_rect().has_point(event.position):
			touch_move_id=event.index
			touch_move_center=event.position
			touch_motion=Vector2.ZERO
			get_viewport().set_input_as_handled()
			return
		if not event.pressed and event.index==touch_move_id:
			touch_move_id=-1
			touch_motion=Vector2.ZERO
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenDrag and event.index==revive_touch_id:
		if not revive_hint.get_global_rect().has_point(event.position):
			revive_touch_id=-1
			rehearsal_transport.submit_rehearsal_input(touch_motion,map_root.yaw,map_root.pitch,false)
		get_viewport().set_input_as_handled()
		return
	if rehearsal_transport.rehearse_revive and event is InputEventScreenDrag and event.index==touch_move_id:
		touch_motion=((event.position-touch_move_center)/86.0).limit_length()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(wave_visual_transport) and wave_visual_transport.rehearse_reload and event is InputEventKey and event.physical_keycode==KEY_R and event.pressed and not event.echo:
		_request_handgun_reload()
		get_viewport().set_input_as_handled()
		return
	if rehearsal_transport.rehearse_mercer_gate and event is InputEventKey and event.physical_keycode==KEY_E and not event.echo and rehearsal_transport.near_closed_mercer_gate(map_root.player.position):
		if event.pressed and local_stance=="alive":
			rehearsal_transport.submit_mercer_purchase()
		get_viewport().set_input_as_handled()
		return
	if rehearsal_transport.rehearse_minimarket_repair and event is InputEventKey and event.physical_keycode==KEY_E and not event.echo and rehearsal_transport.can_target_minimarket_repair(rehearsal_transport.local_id):
		if event.pressed and local_stance=="alive":
			rehearsal_transport.submit_minimarket_repair()
		get_viewport().set_input_as_handled()
		return
	if rehearsal_transport.rehearse_revive and event is InputEventKey and event.physical_keycode==KEY_E and not event.echo:
		rehearsal_transport.submit_rehearsal_input(Vector2.ZERO,map_root.yaw,map_root.pitch,event.pressed)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.device!=InputEvent.DEVICE_ID_EMULATION and wave_visual_active and is_instance_valid(wave_visual_transport) and wave_visual_transport.handgun_round_active() and local_stance=="alive" and not bool(wave_visual_transport.wave_shot_private.get("reloading",false)) and not controls_panel.get_global_rect().has_point(event.position):
		# Publish the latest local view through the normal validated pose
		# channel before requesting a shot with no target/origin payload.
		rehearsal_transport.submit_rehearsal_input(Vector2.ZERO,map_root.yaw,map_root.pitch)
		wave_visual_transport.submit_wave_shot()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		rehearsal_look_held=event.pressed
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and rehearsal_look_held and event.device!=InputEvent.DEVICE_ID_EMULATION:
		map_root.aim(event.relative.limit_length(180.0))
		get_viewport().set_input_as_handled()

func shutdown()->void:
	shutting_down=true
	developer_reload_visual_age=-1.0
	rehearsal_active=false
	rehearsal_look_held=false
	touch_move_id=-1
	touch_motion=Vector2.ZERO
	wave_visual_active=false
	wave_visual_mirrors.clear()
	if is_instance_valid(viewport):
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hide()
