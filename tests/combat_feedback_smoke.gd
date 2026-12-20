extends SceneTree

## Bounded QA, not an unassisted clear: direct hits accelerate real wave
## progression, and the gate walk starts at a marked near-gate setup position.
## Use Godot 4.8 --fixed-fps 60; optional output folder is a -- trailing arg.
var captures_ok:=true

func _initialize()->void:
	call_deferred("run")

func land_swing(g:Node,position:Vector3)->bool:
	var actor:Node3D=g.wave_actors[0]
	actor.global_position=position
	var kind:String=actor.get_meta("kind")
	var attack:=preload("res://zombie_motion.gd").attack_shape(kind)
	preload("res://zombie_attack_timeline.gd").begin(actor)
	actor.set_meta("attack",attack.x+attack.y*0.65-0.01)
	var hp:int=g.health
	g.process_wave(0.025)
	return g.health<hp

func click_button(b:Button)->void:
	var p:=b.get_global_rect().get_center()
	var cursor:=InputEventMouseMotion.new()
	cursor.position=p
	cursor.global_position=p
	root.push_input(cursor,true)
	for down:bool in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=p
		click.global_position=p
		click.pressed=down
		root.push_input(click,true)

func finish_waves(g:Node)->bool:
	for w in range(1,4):
		if g.wave!=w:
			return false
		for j in range(36):
			for actor:Node3D in g.wave_actors.duplicate():
				g.hit_wave_enemy(actor,actor.global_position+Vector3.UP,99)
			if g.wave_actors.is_empty() and g.wave_queue.is_empty():
				break
			g.update_horde(3.0)
		if not g.wave_actors.is_empty() or not g.wave_queue.is_empty():
			return false
		if w<3:
			if g.wave_cleared or g.wave_delay<=0:
				return false
			if g.night_district:
				var b:Button=g.upgrade_kiosk.continue_button
				if not b.is_visible_in_tree():
					return false
				click_button(b)
				if g.wave_delay>0.01:
					return false
				g.process_wave(1.0/60.0)
			else:
				g.process_wave(2.4)
	return g.wave_cleared

func render(tag:String)->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var path:=args[0].path_join(tag+".png")
	var result:=root.get_texture().get_image().save_png(path)
	captures_ok=captures_ok and result==OK
	print("FEEDBACK RENDER ",tag," ",result)

func move_touch(p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=11
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func advance_from_rooftop(roof:Node)->Node:
	# Only the test setup positions the player nearby. Input walks the last
	# stretch, and game code itself opens the threaded campaign gate.
	roof.set_camera_mode(false)
	roof.yaw=0.0
	roof.player.position=roof.exit_position()+Vector3(0,0,1.85)
	roof.move_camera()
	var p:=root.get_visible_rect().size*Vector2(0.25,0.64)
	move_touch(p,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=11
	drag.position=p+Vector2(0,-76)
	drag.relative=Vector2(0,-76)
	root.push_input(drag,true)
	var walked:=false
	for i in range(50):
		var before:Vector3=roof.player.position
		roof._process(1.0/60.0)
		walked=walked or roof.player.position.distance_to(before)>0.003
		if roof.changing_map:
			break
	if not roof.changing_map or not walked:
		move_touch(p,false)
		print("FEEDBACK ROOF GATE FAILED ",roof.player.position," touch=",roof.touch_id)
		return null
	print("FEEDBACK ROOF GATE native touch crossed, actual loader=",roof.stage_loader.status_label.text)
	move_touch(p,false)
	for i in range(500):
		await process_frame
		if is_instance_valid(current_scene) and current_scene!=roof and current_scene.district==9:
			var next:=current_scene
			next.set_process(false)
			return next
	return null

func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var hud=g.combat_feedback_hud
	var tests:Dictionary={}
	g.player.global_position=Vector3(0,0,18)
	g.set_camera_mode(true)
	var p:Vector3=g.player.global_position
	tests["real_topdown_swing"]=land_swing(g,p+Vector3(0.65,0,0.0))
	hud._process(0.0)
	tests["topdown_right"]=hud.cue_at.is_finite() and hud.direction.x>0.90
	tests["topdown_behind"]=hud.direction_for(p+Vector3(0,0,0.8)).y>.90
	await render("hit_topdown")
	g.set_camera_mode(false)
	g.yaw=0.0
	g.move_camera()
	tests["real_shoulder_swing"]=land_swing(g,p+Vector3(-0.65,0,0.0))
	hud._process(0.0)
	tests["shoulder_left"]=hud.cue_at.is_finite() and hud.direction.x<-.90
	tests["behind_lens_unflipped"]=hud.direction_for(g.camera.global_position+Vector3(0,0,4.0)).y>.75
	await render("hit_shoulder")
	paused=true
	hud._process(0.0)
	tests["pause_hides_cue"]=not hud.cue_at.is_finite()
	paused=false
	hud._process(0.0)
	g.touch_id=2
	g.touch_start=hud.cue_at
	hud._process(0.0)
	tests["pad_avoided"]=not hud.cue_at.is_finite() or hud.cue_at.distance_to(g.touch_start)>=103.0
	g.touch_id=-1
	g.tick=hud.cue_until+0.01
	hud._process(0.0)
	tests["cue_expires"]=not hud.cue_at.is_finite()
	var old:float=hud.cue_until
	g.hurt_player(1)
	tests["non_directional_legacy"]=is_equal_approx(hud.cue_until,old)
	g.money=37
	tests["street_clears"]=finish_waves(g)
	hud._process(0.0)
	tests["street_recap"]=hud.recap_active and hud.recap_eliminations==18 and hud.recap_waves==3 and hud.recap_coins==37 and is_instance_valid(g.gate)
	g.money=42
	hud._process(0.0)
	tests["recap_live_coins"]=hud.recap_coins==42
	await render("district_recap")
	g.tick=hud.recap_until+0.01
	hud._process(0.0)
	tests["recap_expires_no_gate_lock"]=not hud.recap_active and g.wave_cleared
	g.queue_free()
	await process_frame
	var roof:Node=(load("res://levels/rooftop_relay.tscn") as PackedScene).instantiate()
	root.add_child(roof)
	current_scene=roof
	roof.set_process(false)
	await process_frame
	roof.money=91 # readable controlled accounting amount, not a no-cheat score claim
	tests["rooftop_clears"]=finish_waves(roof)
	var mid=roof.combat_feedback_hud
	mid._process(0.0)
	tests["rooftop_recap_and_next_gate"]=mid.recap_active and mid.recap_eliminations==27 and mid.recap_waves==3 and mid.recap_coins==91 and roof.banner.text=="DISTRICT CLEARED" and roof.banner.visible and roof.has_next_district() and is_instance_valid(roof.gate) and roof.gate_message.text=="NIGHT DISTRICT  >"
	print("FEEDBACK ROOF banner=",roof.banner.text," recap=",[mid.recap_waves,mid.recap_eliminations,mid.recap_coins]," next=",roof.gate_message.text)
	roof.set_camera_mode(false)
	roof.yaw=0.0
	roof.player.position=roof.exit_position()+Vector3(0,0,2.55)
	roof.move_camera()
	await render("rooftop_district_recap")
	var final:Node=await advance_from_rooftop(roof)
	tests["real_rooftop_gate_loads_night_with_carryover"]=is_instance_valid(final) and final.night_district and final.money==91 and int(get_meta("run_checkpoint",{}).get("district",0))==9
	if not is_instance_valid(final):
		print("COMBAT FEEDBACK ",tests)
		quit(1)
		return
	final.set_camera_mode(true)
	tests["final_clears"]=finish_waves(final)
	var outro=final.combat_feedback_hud
	outro._process(0.0)
	tests["final_recap"]=outro.recap_active and outro.recap_eliminations==72 and final.night_combat.kills==72 and outro.recap_waves==3 and outro.recap_coins==final.money and final.money>=91 and final.banner.text=="RUN COMPLETE" and final.banner.visible and not final.has_next_district() and not is_instance_valid(final.gate)
	print("FEEDBACK D9 banner=",final.banner.text," recap=",[outro.recap_waves,outro.recap_eliminations,outro.recap_coins]," has_next=",final.has_next_district())
	var elapsed_ttl:float=outro.recap_until-final.tick
	var original_score:int=final.night_combat.score
	var fx:Node=final.arcade_feedback
	fx._process(0.0)
	var score:Label=fx.score_label
	# Explicit pixel bounds for the existing earned-score pop when it is most
	# likely to get near the final recap in the same deterministic clear.
	var pop:=score.get_global_transform()*Rect2(Vector2.ZERO,score.size)
	var card:Rect2=outro.get_global_transform()*outro.recap_rect()
	tests["final_card_keeps_real_title_and_earned_score"]=outro.night_final_title=="RUN COMPLETE" and score.visible and fx.score_gain==original_score and score.text=="+%d SCORE"%original_score and card.end.y<=184.001 and not card.intersects(pop)
	print("FEEDBACK FINAL native logical card=",card," +SCORE=",pop," delta_until_title=",final.banner_left," delta_until_stats=",elapsed_ttl)
	tests["original_3s_banner_and_5s_recap"]=is_equal_approx(float(final.banner_left),3.0) and is_equal_approx(elapsed_ttl,5.0)
	await render("night_run_complete_recap")
	var start_tick:float=final.tick
	for i in range(165):
		final._process(1.0/60.0)
	outro._process(0.0)
	tests["title_and_stats_both_live_at_2_75"]=outro.night_final_title=="RUN COMPLETE" and outro.recap_active and final.banner.visible
	for i in range(25):
		final._process(1.0/60.0)
	outro._process(0.0)
	tests["title_ends_first_stats_remain"]=not final.banner.visible and outro.night_final_title.is_empty() and outro.recap_active and is_equal_approx(float(final.tick)-start_tick,190.0/60.0)
	await render("night_recap_after_title_expires")
	for i in range(113):
		final._process(1.0/60.0)
	outro._process(0.0)
	tests["final_recap_expires_without_phantom_gate"]=not outro.recap_active and final.wave_cleared and not final.has_next_district() and final.night_combat.score==original_score and is_equal_approx(float(final.tick)-start_tick,303.0/60.0)
	tests["requested_screenshots"]=captures_ok
	print("COMBAT FEEDBACK ",tests)
	quit(1 if tests.values().has(false) else 0)
