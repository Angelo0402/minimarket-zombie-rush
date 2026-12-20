extends SceneTree

func _initialize()->void:
	call_deferred("run")

func in_map_boxes(g:Node, expected:AABB)->bool:
	for volume:AABB in g.map_boxes:
		if volume.is_equal_approx(expected):
			return true
	return false

func run()->void:
	var street:Node=load("res://main.tscn").instantiate()
	root.add_child(street)
	street.set_process(false)
	street.player.position=Vector3(0,0,4.0)
	street.set_camera_mode(true)
	var roof:MeshInstance3D=street.overhead_panels[0]
	var t:Vector3=street.player.position+Vector3.UP*0.85
	var ray:Vector3=street.camera.project_ray_origin(street.camera.unproject_position(t))
	var roof_bounds:AABB=roof.global_transform*roof.get_aabb()
	var blocks:bool=roof_bounds.intersects_segment(ray,t)==null or roof.visible # shoulder: roof stays, no cutaway
	var only_visual:bool=not street.top_down and roof.visible and in_map_boxes(street,roof_bounds)
	street.set_camera_mode(false)
	var restored:=roof.visible
	var boiler:Node=load("res://levels/boiler_tunnels.tscn").instantiate()
	root.add_child(boiler)
	boiler.set_process(false)
	boiler.set_camera_mode(true)
	boiler.player.position=Vector3(0,0,11.0)
	boiler.move_camera()
	var pair:Dictionary=boiler.overhead_beams[0]
	var beam:MeshInstance3D=pair.beam
	var beam_bounds:AABB=beam.global_transform*beam.get_aabb()
	var clips:bool=not boiler.top_down and beam.visible and pair.trim.visible and in_map_boxes(boiler,beam_bounds) and boiler.overhead_beams[1].beam.visible
	boiler.player.position=Vector3(0,0,16.0)
	boiler.move_camera()
	var recovers:=beam.visible
	boiler.set_camera_mode(false)
	var shoulder_beam:=beam.visible
	var flags:= [blocks,only_visual,restored,clips,recovers,shoulder_beam]
	print("CAMERA_CUTAWAY ",flags)
	quit(0 if not flags.has(false) else 1)
