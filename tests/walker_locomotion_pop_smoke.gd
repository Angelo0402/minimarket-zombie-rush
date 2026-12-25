extends SceneTree

const Motion := preload("res://levels/open_world_walker_motion.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var a:Node3D
	for frame in 1800:
		for candidate in g.wave_actors:
			if candidate.has_meta(&"walker_player") and not candidate.has_meta(&"walker_ground_presenting") and not candidate.has_meta(&"walker_window_presenting"):
				a=candidate
				break
		if a:break
		await process_frame
	if not a:
		print("WALKER_POP FAIL no campaign walker"); quit(1); return
	a.set_meta(&"attack",-1.)
	a.set_meta(&"vfx_stagger_age",1.)
	var dt:=1./60.
	var mismatches:=0
	# Alternating advancing/blocked updates from collision and path corrections.
	Motion.tick(a,dt)
	for frame in 24:
		if frame%2==0:a.position.x+=.015
		Motion.tick(a,dt)
		if a.get_meta(&"walker_clip")==&"Idle":mismatches+=1
	var held_phase:=float(a.get_meta(&"walker_cycle"))
	Motion.tick(a,dt)
	var held:=is_equal_approx(held_phase,float(a.get_meta(&"walker_cycle")))
	for frame in 12:Motion.tick(a,dt)
	var stopped:bool=a.get_meta(&"walker_clip")==&"Idle"
	a.set_meta(&"attack",0.)
	Motion.tick(a,dt)
	var attack:bool=a.get_meta(&"walker_clip")==&"Punch"
	print("WALKER_POP idle_in_24_jitter_frames=",mismatches," stance_hold=",held," settled=",stopped," attack=",attack)
	quit(0 if mismatches==0 and held and stopped and attack else 1)
