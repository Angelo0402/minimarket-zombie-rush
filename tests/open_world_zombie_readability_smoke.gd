extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	print("FAIL zombie readability: ",msg);quit(1)
func run()->void:
	change_scene_to_file("res://menu/title.tscn");await scene_changed
	current_scene.play.pressed.emit();await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing and not g.wave_actors.is_empty():break
		await process_frame
	for i in 110:
		await process_frame
	var a:Node3D
	for actor in g.wave_actors:
		if actor.get_meta(&"zombie_readability",false):a=actor;break
	if not is_instance_valid(a):return fail("no normal actor with style")
	var mount:Node3D=a.get_meta(&"walker_visual")
	var rig:Skeleton3D=a.get_meta(&"walker_rig")
	var mesh:MeshInstance3D=a.get_meta(&"walker_mesh")
	if not is_equal_approx(mount.scale.x,1.17) or not is_equal_approx(mount.scale.y,1.) or not is_equal_approx(mount.scale.z,1.11):return fail("width or height scale wrong")
	if rig.get_bone_count()!=23 or not a.get_meta(&"muse_zombie",false) or not a.get_meta(&"walker_player").has_animation(&"Walk"):return fail("zombie10 skeleton/clip changed")
	var surfaces:=mesh.mesh.get_surface_count()
	for i in surfaces:
		var m:Material=mesh.get_surface_override_material(i)
		var src:Material=mesh.mesh.surface_get_material(i)
		if not m or m==src or not m.next_pass or not m.next_pass is ShaderMaterial:return fail("source material mutated or outline missing")
		if src and src.next_pass==m.next_pass:return fail("source has new outline")
		var shader:Shader=m.next_pass.shader
		if shader.resource_path!="res://levels/open_world_zombie_outline.gdshader" or shader.code.contains("depth_test_disabled"):return fail("x-ray outline or wrong shader")
	var b:AABB=a.get_meta(&"walker_idle_bounds")
	if b.size.y<=1.0 or b.size.y>1.70:return fail("height invalid")
	print("PASS zombie readability: original 23-bone rig, X +17%, Z +11%, Y unchanged, surfaces=",surfaces,", height=",b.size.y)
	quit(0)
