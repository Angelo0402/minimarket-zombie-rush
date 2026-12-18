extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_camera_mode(false)
	g.set_look_sensitivity(1.0)
	g.invert_look_x=false
	g.invert_look_y=false
	g.yaw=0.0
	g.pitch=0.0
	g.move_camera()
	var original:Vector3=-g.camera.basis.z
	g.aim(Vector2(40,-25))
	g.move_camera()
	var normal:Vector3=-g.camera.basis.z
	var directions:bool=normal.x>original.x and normal.y>original.y
	g.yaw=0.0
	g.pitch=0.0
	g.invert_look_x=true
	g.aim(Vector2(40,-25))
	g.move_camera()
	var x_inverted:Vector3=-g.camera.basis.z
	directions=directions and x_inverted.x<original.x and x_inverted.y>original.y
	g.yaw=0.0
	g.pitch=0.0
	g.invert_look_x=false
	g.invert_look_y=true
	g.aim(Vector2(40,-25))
	g.move_camera()
	var y_inverted:Vector3=-g.camera.basis.z
	directions=directions and y_inverted.x>original.x and y_inverted.y<original.y
	g.invert_look_y=false
	g.player.position=Vector3(3,0,10.2)
	g.yaw=PI
	g.pitch=0.0
	g.move_camera()
	var wall:bool=g.camera.position.z>9.45 and g.camera.position.z<10.1 and g.camera_extension<1.1
	var compressed:float=g.camera_extension
	g.player.position=Vector3(0,0,17)
	g.yaw=0.0
	g.move_camera(1./60.0)
	var restored:bool=g.camera_extension>compressed and g.camera_extension<2.9
	for i in range(120):
		g.move_camera(1./60.0)
	restored=restored and g.camera.position.is_equal_approx(Vector3(0.92,2.48,19.92))
	var car:AABB=g.cars[1].volume
	var o:=Vector3(car.get_center().x,car.end.y-0.16,car.position.z-0.6)
	var car_trace:bool=g.obstruction_distance(o,o+Vector3(0,0,4),car,4.0)<0.4
	print("CAMFEEL ",[directions,wall,restored,car_trace])
	quit(0 if directions and wall and restored and car_trace else 1)
