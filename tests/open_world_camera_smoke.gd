extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for frame in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	g.player.position = Vector3(0,0,22.2)
	g.player.rotation.y = 0.0
	g.yaw = 0.0
	g.move_camera()
	var start:Vector3 = g.player.position
	var camera_start:Vector3 = g.camera.position
	var initial_basis:Vector3 = -g.camera.basis.z
	g.yaw = .4
	g.move_camera()
	var look_only:bool = not g.camera.position.is_equal_approx(camera_start) and not (-g.camera.basis.z).is_equal_approx(initial_basis) and is_zero_approx(g.player.rotation.y) and g.player.position.is_equal_approx(start)
	var shoulder:Vector3 = Basis(Vector3.UP,-g.yaw)*(g.camera.position - start)
	var closer_to_center:bool = shoulder.x > 0.65 and shoulder.x < 1.19
	g.stick = Vector2(0,-1)
	g._process(1.0/60.0)
	g.stick = Vector2.ZERO
	var moved:bool = not g.player.position.is_equal_approx(start) and g.player.rotation.y > 0.0 and g.player.rotation.y < g.yaw
	g.fire_cd = 0.0
	var before:int = g.pistol_ammo
	g.fire()
	var fired:bool = g.pistol_ammo == before-1 and is_equal_approx(g.player.rotation.y,g.yaw)
	var elbow:Node3D = g.player.get_node("Body/ArmR/Elbow")
	var before_focus:float = elbow.rotation.x
	g.stick = Vector2(0,-1)
	var before_stride:Vector3 = g.player.position
	for i in 10:
		g._process(1.0/60.0)
	var during:bool = g.camera.fov < 63.0 and elbow.rotation.x < before_focus - .03 and g.player.position.distance_to(before_stride)>.15
	g.stick = Vector2.ZERO
	for i in 90:
		g._process(1.0/60.0)
	var recovers:bool = g.camera.fov > 64.99
	var ok := look_only and closer_to_center and moved and fired and during and recovers
	print("OPEN CAMERA look_only=",look_only," shoulder_x=",shoulder.x," moved=",moved," fired=",fired," focus=",during," recover=",recovers," pass=",ok)
	quit(0 if ok else 1)
