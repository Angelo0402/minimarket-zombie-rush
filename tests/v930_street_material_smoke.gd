extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var slots := {15.0:[Vector3(18.8,.16,16.5),false,.50],10.4:[Vector3(17.6,.08,2.75),true,.69],21.13:[Vector3(31,.23,23),false,.72]}
	var count := 0
	var ok:bool = g.map_boxes.size()==350 and hash(var_to_bytes(g.map_boxes))==1899042332 and g.find_children("*","Light3D",true,false).size()==36
	for n in g.find_children("*","MeshInstance3D",true,false):
		var m = n.material_override
		if not (m is ShaderMaterial and m.shader and m.shader.resource_path.ends_with("/d1_street_surface.gdshader")): continue
		count+=1
		var matched := false
		for z in slots.keys():
			var a:Array=slots[z]
			if is_equal_approx(n.position.z,z) and n.mesh is BoxMesh and n.mesh.size.is_equal_approx(a[0]) and m.get_shader_parameter("is_sidewalk")==a[1] and is_equal_approx(m.get_shader_parameter("base_roughness"),a[2]):
				matched=true
				slots.erase(z)
				break
		ok = ok and matched
	var initial:Vector3=g.player.position
	var crossed_in:=false
	var crossed_out:=false
	for target in [Vector3(0,0,7.8), Vector3(0,0,13.0)]:
		for i in 1200:
			var diff:Vector3=target-g.player.position
			diff.y=0
			if diff.length()<.2: break
			var local:Vector3=Basis(Vector3.UP,-g.yaw)*diff.normalized()
			g.stick=Vector2(local.x,local.z)
			await process_frame
		if target.z<9: crossed_in=g.player.position.z<8.1
		else: crossed_out=g.player.position.z>12.7
	g.stick=Vector2.ZERO
	ok=ok and count==3 and slots.is_empty() and crossed_in and crossed_out and g.district==1
	print("STREET surfaces=",count," initial=",initial," final=",g.player.position," in/out=",crossed_in,"/",crossed_out," pass=",ok)
	quit(0 if ok else 1)
