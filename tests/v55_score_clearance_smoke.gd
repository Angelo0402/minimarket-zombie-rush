extends SceneTree
## Deterministic portable layout/real kill receipt test; independent live touch
## video is a separate gate. Run with Godot --headless --path . --script this file.
var game:Node3D
var feedback:Node3D
var failed:=false

func _initialize()->void:
	run.call_deferred()

func check(ok:bool, name:String)->void:
	print("V55 ",name," ", "PASS" if ok else "FAIL")
	failed=failed or not ok

func frame_clearance(tag:String)->void:
	var label:Label=feedback.score_label
	var world:=label.get_global_transform()
	var draw_rect:=world*Rect2(Vector2.ZERO,label.size)
	var view:Vector2=(label.get_parent() as Control).size
	check(draw_rect.position.y>=180.0 and draw_rect.end.y<=view.y-224.0 and draw_rect.position.x>=26.0 and draw_rect.end.x<=view.x-26.0,tag+" rect "+str(draw_rect)+" view "+str(view))
	check(label.mouse_filter==Control.MOUSE_FILTER_IGNORE and label.visible,tag+" visible, no touch")
	var aim:=Rect2(view*0.5-Vector2(26,26),Vector2(52,52))
	check(not aim.intersects(draw_rect),tag+" clear of center aim")

func run()->void:
	seed(553315)
	var scene:PackedScene=load("res://levels/night_district.tscn")
	game=scene.instantiate()
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	feedback=game.arcade_feedback
	feedback.set_process(false)
	await process_frame
	for a in game.wave_actors:
		a.queue_free()
	game.wave_actors.clear()
	game.wave_queue.clear()
	game.wave_delay=-1.0
	var real_scored:=0
	var kill_count:=0
	for dimensions in [Vector2i(1560,878),Vector2i(1734,720)]:
		root.content_scale_size=dimensions
		root.size=dimensions
		await process_frame
		await process_frame
		for overhead in [true,false]:
			game.set_camera_mode(overhead)
			game.player.position=Vector3(0,0,15)
			game.yaw=0.0
			game.move_camera()
			feedback._process(1.0)
			var gained:=0
			for pos in [Vector3(-3,0,3),Vector3(2,0,20),Vector3(0,0,10)]:
				var previous:int=game.night_combat.score
				game.spawn_wave_actor("walker",pos,0)
				var target:Node3D=game.wave_actors.back()
				target.set_meta("hp",1)
				game.hit_wave_enemy(target,pos+Vector3.UP*0.65,2,Vector3.FORWARD,"pistol")
				gained+=game.night_combat.score-previous
				real_scored+=game.night_combat.score-previous
				kill_count+=1
				await process_frame
				feedback._process(0.0)
				frame_clearance("%s_%s_%s_peak"%[str(dimensions),str(overhead),str(pos)])
				feedback._process(0.075)
				frame_clearance("%s_%s_%s_fade"%[str(dimensions),str(overhead),str(pos)])
			check(gained>0 and feedback.score_label.text=="+%d SCORE"%gained,"real accumulated score, "+str(dimensions)+"/"+str(overhead))
			check(game.money==0 and feedback.money_gain==0,"money waits for pickup")
			feedback._process(1.0)
			check(not feedback.score_label.visible,"award expires")
	check(game.night_combat.kills==kill_count and game.night_combat.score==real_scored,"exact scoring receipt")
	check(int(game.arcade_weapon_xp.status("pistol").level)>1,"real weapon XP")
	quit(int(failed))
