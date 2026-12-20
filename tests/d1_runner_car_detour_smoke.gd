extends SceneTree
const Detour=preload("res://levels/d1_runner_car_detour.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var game:Node3D=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var a:=Node3D.new()
	game.add_child(a)
	a.position=Vector3(4.412189,0,17.22854)
	a.set_meta("alarm_slot",1)
	var target:=Vector3(4.42,0,22.4)
	var padded:Rect2=game.cars[1].footprint.grow(0.30)
	var moved_through:=false
	var max_step:=0.0
	var routes:=0
	for i in 400:
		var goal:=Detour.waypoint(game,a,target)
		if goal.is_finite():
			routes+=1
		else:
			goal=target
		var before:=a.position
		var distance:=before.distance_to(goal)
		game.step_around_cars(a,(goal-before).normalized(),minf(2.52/60.0,distance),goal)
		max_step=maxf(max_step,before.distance_to(a.position))
		moved_through=moved_through or padded.has_point(Vector2(a.position.x,a.position.z))
	var valid:=routes>1 and not moved_through and max_step<=0.043 and a.position.distance_to(target)<0.10
	print("D1 SEDAN DETOUR ", valid," routed=",routes," max_step=",max_step," target=",a.position)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if valid else 1)
