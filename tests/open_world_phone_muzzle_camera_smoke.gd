extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var grip:Node3D=g.operator_grip
	if not is_instance_valid(grip):
		print("No Operator grip")
		quit(1)
		return
	var muzzle:Vector3=grip.muzzle()
	g.fire()
	var shot:Dictionary=g.shots_in_flight.back()
	var tip:Vector3=g.to_global(shot.node.position)
	var lamp:Vector3=g.light_flash.global_position
	var box:MeshInstance3D=shot.node.get_child(0)
	var width:float=box.mesh.size.x
	var flash_ok:bool=muzzle.distance_to(tip)<.005 and muzzle.distance_to(lamp)<.005 and width<.06 and shot.damage==1 and g.muzzle_sprite.burst_scale<.7
	# Looking up should expose the upper part of the street, without changing yaw.
	var yaw:float=g.yaw
	g.aim(Vector2(0,-1000))
	g.move_camera()
	var elevation:float=asin(-g.camera.global_basis.z.y)
	var up_ok:bool=elevation>deg_to_rad(35.) and g.yaw==yaw
	# Actual solid market frontage, player on the street side. If the bore
	# crosses the wall the ballistic origin must stay on the player's side.
	g.player.position=Vector3(4.25,0,9.34)
	g.player.rotation.y=0.
	g.yaw=0.
	g.pitch=0.
	g.move_camera()
	grip.pitch=0.
	grip.step(0.,0.)
	g.fire_cd=0.
	var center:Vector3=g.player.position+Vector3.UP*1.03
	var wall_tip:Vector3=g.to_local(grip.muzzle())
	var block:Dictionary=g.nearest_contact(center,wall_tip,true)
	var num:int=g.shots_in_flight.size()
	g.fire()
	var wall_shot:Dictionary=g.shots_in_flight.back()
	var wall_safe:bool=block.kind==1 and g.shots_in_flight.size()==num+1 and wall_shot.node.position.z>block.point.z and g.nearest_contact(center,wall_shot.node.position,true).kind==0
	print("PHONE wall clipped=",wall_safe," block=",block.kind," origin=",wall_shot.node.position," tip=",wall_tip)
	print("PHONE muzzle gap=",muzzle.distance_to(tip)," lamp gap=",muzzle.distance_to(lamp)," tracer width=",width," camera up degrees=",rad_to_deg(elevation)," pass=",flash_ok and up_ok and wall_safe)
	quit(0 if flash_ok and up_ok and wall_safe else 1)
