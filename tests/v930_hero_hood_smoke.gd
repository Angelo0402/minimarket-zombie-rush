extends SceneTree
## Validate actual skinned wardrobe topology; this test does not inspect rendered pixels.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(25.0).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing or not is_instance_valid(g.player):
		await physics_frame
	var rig:Skeleton3D=g.player.get_node("CharacterSkeleton")
	var shell:MeshInstance3D=rig.get_node("OrganicSurvivorSkin")
	var mesh:ArrayMesh=shell.mesh
	var cloth:=mesh.surface_find_by_name("cloth")
	if cloth<0: quit(1);return
	var arr:=mesh.surface_get_arrays(cloth)
	var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
	var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
	var binds:PackedInt32Array=arr[Mesh.ARRAY_BONES]
	var material:=mesh.surface_get_material(cloth) as StandardMaterial3D
	var ok:=shell.is_visible_in_tree() and mesh.get_surface_count()==6 and material.vertex_color_use_as_albedo and colors.size()==points.size()
	var hood:=0
	var orange:=0
	for i in mini(colors.size(),points.size()):
		var p:=points[i]
		if absf(p.x)>0.215 or p.y<1.0 or p.y>1.22 or p.z<0.20: continue
		var id:=shell.skin.get_bind_bone(binds[i*4])
		if id<0: id=rig.find_bone(shell.skin.get_bind_name(binds[i*4]))
		if id!=rig.find_bone("Spine") or weights[i*4]<0.9: continue
		if colors[i].r>colors[i].g*1.3: orange+=1
		else: hood+=1
	var total:=0
	for s in mesh.get_surface_count():total+=mesh.surface_get_array_len(s)
	var start:Vector3=g.player.position
	var cam:Camera3D=g.camera
	g.stick=Vector2(0,-1)
	for i in 20:await physics_frame
	g.stick=Vector2.ZERO
	ok=ok and hood>10 and orange>10 and total>2771 and total<=3071 and cam==g.camera and cam.is_current() and start.distance_to(g.player.position)>0.2
	print("HOOD_LIVE hood=",hood," tab=",orange," vertices=",total," pass=",ok)
	quit(0 if ok else 1)
