extends SceneTree
var g:Node3D
const ZMIN=8.905
const ZMAX=9.155
func _initialize()->void:call_deferred("run")
func intrusion(a:Node3D,outer:bool)->float:
	var max_dist:=0.0
	var rig:Skeleton3D=a.get_node("CharacterSkeleton")
	rig._process(1./60.)
	rig.force_update_all_bone_transforms()
	for mount:BoneAttachment3D in rig.get_children():
		var joint:=rig.global_transform*rig.get_bone_global_pose(mount.bone_idx)
		for n in mount.get_children():
			if not n is MeshInstance3D and not n is MultiMeshInstance3D:
				continue
			if not n.is_visible_in_tree():continue
			var b:AABB=n.get_aabb()
			for j in range(8):
				var p:Vector3=joint*n.transform*b.get_endpoint(j)
				if absf(p.x)>=1.43 and absf(p.x)<=7.21 and p.y>=0 and p.y<=3.81:
					var d:=ZMAX-p.z if outer else p.z-ZMIN
					max_dist=maxf(max_dist,d)
	return max_dist
func fresh()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.wave=3
	g.horde_delay=1000
func run()->void:
	var outside=args_out()
	await fresh()
	g.set_camera_mode(false)
	g.player.position=Vector3(-1.35,0,5.75)
	g.yaw=PI-.26
	g.pitch=-.015
	g.move_camera(1.)
	var motions:Dictionary={}
	for outer in [true,false]:
		for x:float in [-2.65,2.65]:
			for kind:String in ["walker","runner","brute"]:
				var start:=Vector3(x,0,10.0 if outer else 8.1)
				g.spawn_wave_actor(kind,start,0)
				var a:Node3D=g.wave_actors.back()
				a.rotation.y=PI if outer else 0.0
				var direct:=Vector3.FORWARD if outer else Vector3.BACK
				var peak:=0.0
				for i in range(31):
					g.step_around_cars(a,direct,.034)
					load("res://zombie_motion.gd").animate(a,kind,1.,-1.,0.,1./60.)
					peak=maxf(peak,intrusion(a,outer))
				var root_gap:=a.position.z-ZMAX if outer else ZMIN-a.position.z
				if not outside.is_empty() and outer and x<0 and kind=="brute" and DisplayServer.get_name()!="headless":
					g.move_camera(1.)
					await process_frame
					await RenderingServer.frame_post_draw
					assert(root.get_texture().get_image().save_png(outside.path_join("market_wall.png"))==OK)
				var before_hp:int=g.health
				g.player.position=Vector3(x,0,8.6 if outer else 9.45)
				a.set_meta("attack",.0)
				a.set_meta("attack_contact_consumed",false)
				for j in range(38):
					g.process_wave(1./40.)
					if not g.wave_actors.has(a):break
				var hit_through:bool=g.health<before_hp
				if g.wave_actors.has(a):
					g.hit_wave_enemy(a,a.global_position+Vector3.UP,1,direct)
				var during_recoil:=intrusion(a,outer)
				if g.wave_actors.has(a):
					g.hit_wave_enemy(a,a.global_position+Vector3.UP,40,direct)
				var during_fall:=0.0
				for i in range(31):
					await process_frame
					during_fall=maxf(during_fall,intrusion(a,outer))
				motions["%s,%s,%s"%[outer,x,kind]]={"root_gap":snappedf(root_gap,.001),"walking":snappedf(peak,.001),"recoil":snappedf(during_recoil,.001),"fall":snappedf(during_fall,.001),"through":hit_through}
				g.health=100
				g.wave_delay=-1
				g.wave_cleared=false
				a.queue_free()
				g.player.position=Vector3(-1.35,0,5.75)
	print("MARKET_RIG_TRACE ",JSON.stringify(motions))
	var ok:=motions.size()==12
	for item in motions.values():
		ok=ok and item.root_gap>=0.24 and item.walking<=0.015 and item.recoil<=0.015 and item.fall<=0.015 and not item.through
	quit(0 if ok else 1)
func args_out()->String:
	var a:=OS.get_cmdline_user_args()
	return "" if a.is_empty() else a[0]
