extends SceneTree
## Real Title → Play normal walker; validates mesh data, not rendered pixels.
const Head=preload("res://art/enemies/walker_head_mesh.gd")
const Torso=preload("res://art/enemies/walker_torso_mesh.gd")
const Arm=preload("res://art/enemies/walker_arm_mesh.gd")

func _initialize()->void:
	run.call_deferred()

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for tick in 1500:
		for actor in g.wave_actors:
			if not actor.has_meta(&"d1_ground_elapsed"):continue
			var rig=actor.get_node("CharacterSkeleton")
			var ok:bool=g.district==1 and actor.get_meta("kind")=="walker" and actor.get_meta("hp")==g.WALKER_HP and rig.scale.is_equal_approx(Vector3.ONE*.88)
			var shades:={}
			var look:int=actor.get_meta(&"d1_walker_look",0)
			var selected:Dictionary={"Head":Head.build(true,look),"Spine":Torso.build(true,look),"Arm_L":Arm.build("L",true),"Arm_R":Arm.build("R",true)}
			var legacy:Dictionary={"Head":Head.build(),"Spine":Torso.build(),"Arm_L":Arm.build("L"),"Arm_R":Arm.build("R")}
			var bound:=0
			var added_vertices:=0
			for joint in ["Head","Spine","Arm_L","Arm_R"]:
				var mount=rig.get_node("Visual_"+joint)
				var palette:={}
				for part in mount.get_children():
					if not part is MeshInstance3D or not part.mesh is ArrayMesh or not part.is_visible_in_tree():continue
					bound+=int(part.mesh==selected[joint])
					var old:Array=legacy[joint].surface_get_arrays(0)
					ok=ok and part.mesh.get_surface_count()==1 and part.mesh!=legacy[joint]
					var arr=part.mesh.surface_get_arrays(0)
					var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
					ok=ok and colors.size()==arr[Mesh.ARRAY_VERTEX].size()
					added_vertices+=colors.size()-old[Mesh.ARRAY_VERTEX].size()
					ok=ok and (arr[Mesh.ARRAY_INDEX].size()==old[Mesh.ARRAY_INDEX].size() or (joint=="Head" and look==1 and arr[Mesh.ARRAY_INDEX].size()==old[Mesh.ARRAY_INDEX].size()+12))
					for c in colors:palette[c.to_html(false)]=true
				shades[joint]=palette.size()
				ok=ok and palette.size()>=4
			ok=ok and bound==4 and added_vertices>=0 and added_vertices<=220
			var start:Vector3=actor.position
			for i in 1200:
				await process_frame
				if is_instance_valid(actor) and not actor.has_meta(&"d1_ground_elapsed") and actor.position.distance_to(start)>.1:break
			ok=ok and is_instance_valid(actor) and actor.position.distance_to(start)>.1
			print("LIVE_WALKER_ART shades=",shades," scoped_meshes=",bound," added_vertices=",added_vertices," pass=",ok)
			quit(0 if ok else 1)
			return
		await process_frame
	quit(2)
