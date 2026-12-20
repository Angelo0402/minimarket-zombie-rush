extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var ok:bool=g.cars.size()==4 and g.alarm_car<0 and g.constrain_move(Vector3(0,0,20),Vector3(13,0,24)).x>12.0
	var car:Node3D=g.cars[1].node
	var actor:Node3D=g.wave_actors[0]
	var indoor:Node3D=g.wave_actors[1]
	g.player.position=Vector3(3.2,0,22.5)
	actor.position=Vector3(2.54,0,22.02)
	indoor.position=Vector3(0,0,5.6)
	var start_distance:=actor.position.distance_to(car.position)
	var player_start:float=actor.position.distance_to(g.player.position)
	var start:=Vector3(5.59,0.61,23.0)
	var target:=Vector3(5.59,0.61,19.50)
	var sweep:Dictionary=g.nearest_contact(start,target)
	ok=ok and sweep.kind==3 and sweep.car==1 and g.alarm_car<0
	var walked:Vector3=g.constrain_move(start*Vector3(1,0,1),Vector3(5.59,0,20.1))
	ok=ok and walked.z>21.4
	# Aim the actual weapon at the car; alarm should wait for projectile contact.
	g.yaw=-0.35
	g.move_camera()
	g.camera.look_at(car.position+Vector3.UP*0.67)
	g.fire()
	ok=ok and g.alarm_car<0
	g.advance_shots(0.60)
	ok=ok and g.alarm_car==1 and g.alarm_left>6.9 and g.cars[1].badge.visible and g.cars[1].horn.playing
	for i in range(105):
		g.process_wave(1.0/60.0)
	ok=ok and actor.get_meta("investigating") and not indoor.get_meta("investigating") and g.distracted_count==1
	ok=ok and actor.position.distance_to(car.position)<start_distance and actor.position.distance_to(g.player.position)>player_start+1.0 and g.health==100
	var left:float=g.alarm_left
	g.trigger_alarm(1)
	ok=ok and is_equal_approx(g.alarm_left,left)
	g.update_alarms(left + 0.01)
	ok=ok and g.alarm_car<0 and not g.cars[1].badge.visible and not g.cars[1].horn.playing
	g.trigger_alarm(1)
	ok=ok and g.alarm_car<0
	var player_before:float=actor.position.distance_to(g.player.position)
	for i in range(47):
		g.process_wave(1.0/60.0)
	ok=ok and not actor.get_meta("investigating") and actor.position.distance_to(g.player.position)<player_before and g.pistol_ammo==11
	print("ALARM final radii ",actor.position.distance_to(car.position)," player ",actor.position.distance_to(g.player.position)," count ",g.distracted_count)
	print("PASS: street bounds, car solid, real projectile alarm, nearby zombies decoy away, no indoor lure, timeout and chase resumes" if ok else "FAIL: street or decoy")
	quit(0 if ok else 1)
