extends SceneTree

const T=preload("res://zombie_attack_timeline.gd")
var results:Dictionary={}

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var game=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	for a:Node3D in game.wave_actors.duplicate():
		a.queue_free()
	game.wave_actors.clear()
	game.wave_queue.clear()
	game.wave_delay=0.0
	game.spawn_wave_actor("walker",Vector3(0,0,15),10)
	var walker:Node3D=game.wave_actors[0]
	game.player.position=walker.position+Vector3(0,0,0.72)
	walker.set_meta("swing",0.0)
	game.process_wave(0.01)
	var initial:int=game.health
	results["begin_is_windup"]=walker.get_meta("combat_pose")==T.WINDUP
	game.process_wave(0.486)
	results["no_early_contact_positive_active_pose"]=game.health==initial and walker.get_meta("combat_pose")==T.ACTIVE and float(walker.get_meta("glb_anim_speed",0.0))>0.0
	game.process_wave(0.001)
	results["contact_at_tick_487"]=game.health==initial-12
	game.process_wave(0.10)
	results["only_one_contact_recovery_pose"]=game.health==initial-12 and walker.get_meta("combat_pose")==T.RECOVERY
	game.process_wave(0.40)
	game.process_wave(0.11)
	results["no_reswing_before_cooldown"]=walker.get_meta("attack")<0.0 and walker.get_meta("swing")>0.0
	game.process_wave(0.030001)
	results["reswing_after_cooldown"]=walker.get_meta("combat_pose")==T.WINDUP
	game.hit_wave_enemy(walker,walker.position+Vector3.UP,1,Vector3.LEFT)
	game.process_wave(0.04)
	results["flinch_cancels_contact"]=game.health==initial-12 and walker.get_meta("attack")<0.0 and walker.get_meta("combat_pose")==T.STAGGER
	T.begin(walker)
	game.player.position=walker.position+Vector3(0,0,1.70)
	game.process_wave(0.90)
	results["distance_rechecked_at_contact_and_latched"]=game.health==initial-12 and walker.get_meta("attack_contact_consumed")
	results["blocked_contact_only"]=not T.ordinary_contact(0.75,0.92,true) and T.ordinary_contact(0.75,0.92,false)
	var dummy:=Node3D.new()
	for kind:String in ["walker","runner","brute"]:
		var timings:=T.timing(kind)
		T.begin(dummy)
		var first:=T.advance(dummy,kind,float(timings.x+timings.w-1)/1000.0)
		var exact:=T.advance(dummy,kind,0.001)
		var remainder:=T.advance(dummy,kind,10.0)
		T.begin(dummy)
		var jump:=T.advance(dummy,kind,10.0)
		var twice:=T.advance(dummy,kind,0.04)
		results[kind+"_exact_and_single_jump"]=not first.contact and exact.contact and not remainder.contact and jump.contact and jump.finished and not twice.contact
		for fps:int in [30,60,120]:
			T.begin(dummy)
			var hits:=0
			var first_frame:=-1
			for frame:int in range(1,2*fps):
				var event:=T.advance(dummy,kind,1.0/fps)
				if event.contact:
					hits+=1
					first_frame=frame
			var mark:=timings.x+timings.w
			var expected:=ceili(float(fps*mark)/1000.0)
			results["%s_%d_fps"%[kind,fps]]=hits==1 and first_frame==expected
			print("CONTACT kind=%s canonical_tick=%d sample_fps=%d first_sample=%d delay_ms=%.3f hits=%d"%[kind,mark,fps,first_frame,first_frame*1000.0/fps-mark,hits])
	dummy.free()
	game.hit_wave_enemy(walker,walker.position+Vector3.UP,50)
	results["dead_pose_latched"]=walker.get_meta("combat_pose")==T.DEAD and walker.get_meta("attack")<0.0
	game.queue_free()
	await process_frame
	await process_frame
	print("ZOMBIE_TIMELINE_QA ",JSON.stringify(results))
	quit(1 if results.values().has(false) else 0)
