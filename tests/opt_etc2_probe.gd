extends SceneTree
## Bloque4 Opt probe PRUEBA: 10 GLB zombies, texture dims, tangents, ETC2 VRAM model.
## ETC2 RGB = 4bpp + full mip chain = w*h*0.5*4/3 bytes. Lossless RGBA8 = w*h*4*4/3.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var names := ["zombie_grocer","zombie_red_dress","zombie_cop","zombie_chef","zombie_butcher","zombie_overalls","zombie_runner","zombie_red_hoodie","zombie_brute","zombie_bloater"]
	var etc2 := 0.0
	var tangent_verts := 0
	var total_verts := 0
	var ok := true
	for n in names:
		var scene: PackedScene = load("res://assets/zombies/%s.glb" % n)
		if scene == null:
			print("PROBE ", n, " LOAD FAIL")
			ok = false
			continue
		var model: Node = scene.instantiate()
		root.add_child(model)
		var meshes: Array = []
		_collect(model, meshes)
		for node in meshes:
			var mesh: Mesh = node.mesh
			for s in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(s)
				var verts: int = arrays[Mesh.ARRAY_VERTEX].size()
				total_verts += verts
				if arrays[Mesh.ARRAY_TANGENT] != null and arrays[Mesh.ARRAY_TANGENT].size() > 0:
					tangent_verts += verts
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				var line := "PROBE %s verts=%d" % [n, verts]
				if mat:
					for pair in [["base", mat.albedo_texture], ["mr", mat.metallic_texture], ["normal", mat.normal_texture]]:
						var tex: Texture2D = pair[1]
						if tex:
							var w := tex.get_width()
							var h := tex.get_height()
							etc2 += float(w * h) * 0.5 * 4.0 / 3.0
							line += " %s=%dx%d" % [pair[0], w, h]
						else:
							line += " %s=none" % pair[0]
							if pair[0] != "normal":
								ok = false
				print(line)
		model.queue_free()
	await process_frame
	await process_frame
	print("PROBE TOTAL zombies=%d verts=%d tangent_verts=%d etc2VRAM_MB=%.2f" % [names.size(), total_verts, tangent_verts, etc2 / 1048576.0])
	## NOTE: Godot 4.8 importer still generates tangents (no GLB TANGENT, no normal map,
	## ensure_tangents=false) - reported above, not a FAIL gate for ETC2.
	print("PROBE RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
