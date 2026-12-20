extends SceneTree
const NORTH=preload("res://levels/mercer_north_street.gd")
const MAP=preload("res://levels/market_block_expansion.gd")
func _initialize()->void: call_deferred("run")
func walk(g:Node3D,a:Vector3,b:Vector3)->Vector3:
	for i in range(500):
		var d:=a.move_toward(b,0.095)
		var out:Vector3=g.constrain_move(a,d)
		if a.distance_to(out)<0.00001: return a
		a=out
	return a
func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	var a:=walk(g,Vector3(0,0,60),Vector3(0,0,77))
	var end:=walk(g,a,Vector3(0,0,84))
	var side:=walk(g,Vector3(0,0,73),Vector3(14,0,73))
	var wrong:=walk(g,Vector3(4.2,0,60),Vector3(4.2,0,75))
	var exit:=walk(g,a,Vector3(0,0,60))
	var f:=Vector3(5,0,69)
	var t:=Vector3(4.1,0,58.70)
	var waypoint:=MAP.next_waypoint(f,t,true)
	var check:=a.z>76.97 and end.z>79.7 and end.z<=80.0 and side.x<8.96 and wrong.z<63.0 and exit.z<60.03 and waypoint.distance_to(f)>0.1 and not MAP.crosses(f,waypoint,0.34,true) and g.get_node_or_null("MercerNorthStreet")!=null
	print("NORTH_KERNEL ",check," ",a," ",end," ",side," ",wrong," ",exit," ",waypoint)
	quit(0 if check else 1)
