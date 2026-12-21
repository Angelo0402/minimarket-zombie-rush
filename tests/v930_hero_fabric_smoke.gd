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
	var ok:=mesh.get_surface_count()==6 and shell.is_visible_in_tree()
	var vertices:=0
	var tab:=0
	var palettes:={}
	for s in mesh.get_surface_count():
		vertices+=mesh.surface_get_array_len(s)
		var m:=shell.get_active_material(s) as StandardMaterial3D
		ok=ok and m!=null and m.next_pass==null
		var key:=mesh.surface_get_name(s)
		if key not in ["cloth","pants"]:continue
		var a:=mesh.surface_get_arrays(s)
		var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var shades:={}
		ok=ok and c.size()==p.size() and m.vertex_color_use_as_albedo and not m.emission_enabled
		for i in mini(c.size(),p.size()):
			var hue:=c[i].to_html(false)
			shades[hue]=int(shades.get(hue,0))+1
			if key=="cloth" and p[i].z>.2 and p[i].y>1 and c[i].r>1.3*c[i].g:tab+=1
		var populated:=0
		for count in shades.values():
			if int(count)>=3:populated+=1
		palettes[key]=populated
	ok=ok and vertices==3009 and palettes.get("cloth",0)>=5 and palettes.get("pants",0)>=4 and tab>=10
	print("FABRIC_LIVE vertices=",vertices," palettes=",palettes," tab=",tab," pass=",ok)
	quit(0 if ok else 1)
