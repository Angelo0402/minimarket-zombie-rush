extends SceneTree
const Motion=preload("res://coop/developer_d1_motion.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var locked_start:=Vector3(10.45,0,32.20)
	var locked:=locked_start
	var max_step:=0.0
	for i in 180:
		var before:=locked
		locked=Motion.step(g,locked,Vector2(0,1),0.0,1.0/60.0)
		max_step=maxf(max_step,before.distance_to(locked))
	var jamb:=Vector3(-3.9,0,8.35)
	for i in 120:
		jamb=Motion.step(g,jamb,Vector2(0,1),0.0,1.0/60.0)
	var road:=Motion.step(g,Vector3(0,0,24),Vector2(0,1),0.0,2.0)
	var correct:=locked.z>locked_start.z and locked.z<33.48 and jamb.z<9.03 and max_step<=0.063 and road.distance_to(Vector3(0,0,24))<=0.188
	correct=correct and not g.paid_gate.is_open and not g.paid_gate.purchased and g.money==0
	print("D1 DEVELOPER MOTION ",correct," gate=",locked," jamb=",jamb," max_step=",max_step," hitch=",road)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if correct else 1)
