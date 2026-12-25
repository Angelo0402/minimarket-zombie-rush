extends SceneTree
## Real Title -> campaign; insert an equipped mesh between atmosphere scans.
## Confirms coating before first draw opportunity and cleanup on actor removal.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	while current_scene.intro_playing:
		await process_frame
	var fx := root.get_node("AtmosphereFx")
	fx.set_effect("sss",true)
	var source: MeshInstance3D
	for n in current_scene.find_children("*","MeshInstance3D",true,false):
		if n.material_overlay is ShaderMaterial and n.material_overlay.shader == fx.SssShader and n.is_visible_in_tree():
			source=n
			break
	if not source:
		printerr("No active gameplay skin for regression")
		quit(1)
		return
	fx._scan=10. # Guard against passing from the timer scan, not the spawn path.
	var count:=int(fx.status().skinned)
	var mesh:=MeshInstance3D.new()
	mesh.name=source.name
	mesh.mesh=source.mesh
	mesh.material_override=source.material_override
	for i in mesh.get_surface_override_material_count():
		mesh.set_surface_override_material(i, source.get_surface_override_material(i))
	source.get_parent().add_child(mesh,true)
	await process_frame
	await process_frame
	var on_spawn:=mesh.material_overlay is ShaderMaterial and int(fx.status().skinned)==count+1
	mesh.free()
	var restored:=int(fx.status().skinned)==count
	print("SSS spawn before timer=",on_spawn," registry restored=",restored)
	quit(0 if on_spawn and restored else 1)
