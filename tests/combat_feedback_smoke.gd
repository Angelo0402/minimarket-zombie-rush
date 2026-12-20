extends SceneTree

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

func finish_waves(g:Node)->bool:
	for w in range(1,4):
		for j in range(28):
			for actor in g.wave_actors.duplicate():
				g.hit_wave_enemy(actor,actor.global_position+Vector3.UP,99)
			if g.wave_queue.is_empty():
				break
			g.update_horde(3.0)
		if w<3:
			if g.wave_cleared or g.wave_delay<=0:
				return false
			g.process_wave(2.4)
	return g.wave_cleared

func render(tag:String)->void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	print("FEEDBACK RENDER ",tag," ",root.get_texture().get_image().save_png("../feedback27_capture/"+tag+".png"))

func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var hud=g.combat_feedback_hud
	var tests:Dictionary={}
	g.player.global_position=Vector3(0,0,18)
	g.set_camera_mode(true) # legacy request: shoulder stays
	g.yaw=0.0
	g.move_camera()
	var p:Vector3=g.player.global_position
	tests["real_shoulder_swing_right"]=land_swing(g,p+Vector3(0.65,0,0.0))
	hud._process(0.0)
	tests["shoulder_right"]=hud.cue_at.is_finite() and hud.direction.x>0.90
	tests["shoulder_behind"]=hud.direction_for(p+Vector3(0,0,4.0)).y>.75 # behind lens, unflipped
	await render("hit_shoulder_right")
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
	# Final district comes from the campaign catalog: Rooftop Relay stopped
	# being last when Night District was appended (district 9, 72 defeats).
	var catalog:=preload("res://levels/campaign_catalog.gd")
	var final:Node=(load(catalog.path_at(catalog.LEVELS.size())) as PackedScene).instantiate()
	root.add_child(final)
	final.set_process(false)
	await process_frame
	final.money=91
	tests["final_clears"]=finish_waves(final)
	var outro=final.combat_feedback_hud
	outro._process(0.0)
	tests["final_recap"]=outro.recap_active and outro.recap_eliminations==72 and outro.recap_waves==3 and outro.recap_coins==91 and final.banner.text=="RUN COMPLETE"
	print("COMBAT FEEDBACK ",tests)
	quit(1 if tests.values().has(false) else 0)
