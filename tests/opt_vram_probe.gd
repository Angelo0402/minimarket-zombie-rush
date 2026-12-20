extends SceneTree
## Opt probe: GLB zombie texture VRAM + tangent presence. PRUEBA.
## VRAM model: lossless RGBA8 + full mip chain = w*h*4*4/3 bytes.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var paths := ["res://assets/zombies/zombie_grocer.glb", "res://assets/zombies/zombie_red_dress.glb", "res://assets/zombies/zombie_cop.glb"]
	var total_vram := 0.0
	var total_mr := 0.0
	var total_base := 0.0
	var tangent_verts := 0
	var total_verts := 0
	for p in paths:
		var scene: PackedScene = load(p)
		var model: Node = scene.instantiate()
		root.add_child(model)
		var mi := model.find_child("*", true, false)
		var meshes: Array = []
		_collect(model, meshes)
		for node in meshes:
			var mesh: Mesh = node.mesh
			for s in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(s)
				var verts: int = arrays[Mesh.ARRAY_VERTEX].size()
				total_verts += verts
				var has_tangent: bool = arrays[Mesh.ARRAY_TANGENT] != null and arrays[Mesh.ARRAY_TANGENT].size() > 0
				if has_tangent:
					tangent_verts += verts
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				var line := "PROBE %s surf=%d verts=%d tangent=%s fmt=%d fmt_tangent=%s" % [p.get_file(), s, verts, str(has_tangent), mesh.surface_get_format(s), str(bool(mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_TANGENT))]
				if mat:
					for pair in [["base", mat.albedo_texture], ["mr", mat.metallic_texture], ["normal", mat.normal_texture]]:
						var tex: Texture2D = pair[1]
						if tex:
							var w := tex.get_width()
							var h := tex.get_height()
							var vram := float(w * h * 4) * 4.0 / 3.0
							total_vram += vram
							if pair[0] == "mr":
								total_mr += vram
							elif pair[0] == "base":
								total_base += vram
							line += " %s=%dx%d(%.2fMB)" % [pair[0], w, h, vram / 1048576.0]
						else:
							line += " %s=none" % pair[0]
				print(line)
		model.queue_free()
	await process_frame
	await process_frame
	print("PROBE TOTAL verts=%d tangent_verts=%d baseMB=%.2f mrMB=%.2f texVRAM_MB=%.2f" % [total_verts, tangent_verts, total_base / 1048576.0, total_mr / 1048576.0, total_vram / 1048576.0])
	print("PROBE PERF texture_mem=%d buffer_mem=%d video_mem=%d" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED), Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)])
	quit(0)
func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
