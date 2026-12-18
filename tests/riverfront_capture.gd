extends SceneTree
## Staged visual capture only. The independent route test verifies native traversal.
var game:Node3D

func _initialize()->void: call_deferred("run")

func snap(folder:String,fname:String,pos:Vector3,heading:float,overhead:bool)->void:
	game.player.position=pos
	game.yaw=heading
	game.pitch=-0.055
	game.set_camera_mode(overhead)
	game.day_exteriors.refresh_zone(pos.z)
	game.move_camera()
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join(fname+".png"))==OK)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	assert(args.size()==1)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	game.intro_playing=false
	game.banner.hide()
	assert(game.has_node("DayRiverfront"))
	await snap(args[0],"01_transit_shoulder",Vector3(0.0,0,198.5),2.64,false)
	await snap(args[0],"02_quay_overhead",Vector3(-16.3,0,214.1),PI,true)
	await snap(args[0],"03_pharmacy_exterior",Vector3(10,0,198.2),3.35,false)
	await snap(args[0],"04_pharmacy_interior",Vector3(15.2,0,211.4),3.54,false)
	print("RIVERFRONT_CAPTURE 4 staged engine PNGs")
	quit()
