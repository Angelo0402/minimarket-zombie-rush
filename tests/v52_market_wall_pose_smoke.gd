extends SceneTree
## Native Title→Play with staged wall probes, plus normal production-AI path probe.
## Headless CPU-sampled surface vertices, not screenshot/pixel verification.
var g:Node3D
const ZMIN=8.905
const ZMAX=9.155
func _initialize()->void:call_deferred("run")
# Measure current deformed vertices, not the invisible legacy attachment boxes.
func intrusion(a:Node3D,outer:bool)->float:
	var peak:=0.
	if not a.has_meta("walker_visual"):return INF
	var rig:Skeleton3D=a.get_meta("walker_rig")
	rig.force_update_all_bone_transforms()
	var points:=0
	for n:MeshInstance3D in a.get_meta("walker_visual").find_children("*","MeshInstance3D",true,false):
		if not n.is_visible_in_tree() or not n.mesh:continue
		var palette:Array[Transform3D]=[]
		if n.skin:
			for idx in n.skin.get_bind_count():
				var bone:=n.skin.get_bind_bone(idx)
				if bone<0:bone=rig.find_bone(n.skin.get_bind_name(idx))
				if bone<0:return INF
				palette.append(rig.get_bone_global_pose(bone)*n.skin.get_bind_pose(idx))
		for s in n.mesh.get_surface_count():
			var arr:=n.mesh.surface_get_arrays(s)
			var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var joints:=PackedInt32Array()
			var w:=PackedFloat32Array()
			if n.skin:
				joints=arr[Mesh.ARRAY_BONES]
				w=arr[Mesh.ARRAY_WEIGHTS]
				if v.is_empty() or joints.is_empty() or joints.size()!=w.size():return INF
			var stride:=int(joints.size()/maxi(v.size(),1))
			for j in v.size():
				var p:=Vector3.ZERO
				if n.skin:
					for k in stride:
						var i:=j*stride+k
						if w[i]>0.:p+=(palette[joints[i]]*v[j])*w[i]
				else:p=v[j]
				p=n.global_transform*p
				points+=1
				if absf(p.x)>=1.43 and absf(p.x)<=7.21 and p.y>=0 and p.y<=3.81:
					peak=maxf(peak,ZMAX-p.z if outer else p.z-ZMIN)
	return peak if points>0 else INF
func fresh()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.wave=3
	g.horde_delay=1000
func run()->void:
	var outside=args_out()
	var slot:=1 if OS.get_cmdline_user_args().has("--cashier") else 0
	await fresh()
	if not g.endless_open_world or g.intro_playing or not g.player.has_meta("angelo_character") or not is_instance_valid(g.operator_grip.grip) or g.camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:
		push_error("Expected actual playable open-world operator with grip and shoulder camera")
		quit(2)
		return
	# Exercise the wall, not the distinct animated window entry scenario.
	g.d1_boarded_entry.release_route()
	g.d1_boarded_entry.routed_wave=g.wave
	g.player.position=Vector3(-1.35,0,5.75)
	g.yaw=PI-.26
	g.pitch=-.015
	g.move_camera(1.)
	# Standard AI chooses its own direction, animation, clearance and attacks.
	g.player.position=Vector3(-2.65,0,7.95)
	g.spawn_wave_actor("walker",Vector3(-2.65,0,10.05),slot)
	var live:Node3D=g.wave_actors.back()
	var live_peak:=0.
	var live_min_gap:=INF
	var live_hp:int=g.health
	for i in 65:
		g.process_wave(1./60.)
		if not g.wave_actors.has(live):break
		# Stop sampling once the actor actually clears the wall via a legitimate route.
		if live.position.z<ZMAX or absf(live.position.x)<1.43:break
		live_min_gap=minf(live_min_gap,live.position.z-ZMAX)
		live_peak=maxf(live_peak,intrusion(live,true))
	print("NATIVE_WALKER_PATH sampled_peak=",live_peak," min_root_gap=",live_min_gap," hp_delta=",live_hp-g.health," mesh=",live.get_meta("walker_model_path"))
	g.wave_actors.erase(live)
	live.queue_free()
	g.health=100
	g.player.position=Vector3(-1.35,0,5.75)
	var motions:Dictionary={}
	for outer in [true,false]:
		for x:float in [-2.65,2.65]:
			for kind:String in ["walker","runner","brute"]:
				var start:=Vector3(x,0,10.0 if outer else 8.1)
				g.spawn_wave_actor(kind,start,slot)
				var a:Node3D=g.wave_actors.back()
				a.rotation.y=PI if outer else 0.0
				var direct:=Vector3.FORWARD if outer else Vector3.BACK
				var peak:=0.0
				for i in range(31):
					g.step_around_cars(a,direct,.034)
					load("res://zombie_motion.gd").animate(a,kind,1.,-1.,0.,1./60.)
					preload("res://levels/open_world_walker_motion.gd").tick(a,1./60.)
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
	print("STAGED_MARKET_RIG_TRACE ",JSON.stringify(motions))
	var ok:=motions.size()==12 and live_min_gap!=INF and live_peak<=0.015
	for item in motions.values():
		ok=ok and item.root_gap>=0.24 and item.walking<=0.015 and item.recoil<=0.015 and item.fall<=0.015 and not item.through
	quit(0 if ok else 1)
func args_out()->String:
	var a:=OS.get_cmdline_user_args()
	for arg in a:
		if not arg.begins_with("--"):return arg
	return ""
