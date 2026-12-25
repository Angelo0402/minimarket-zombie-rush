extends SceneTree
## Muse 01-04 materials smoke: district spawns, shader applied, profiles parse.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var Distrito := load("res://levels/distrito_v3.gd")
	var d = Distrito.spawn(host)
	var applied := 0
	var model = d.get_node("DistritoModel")
	for child in model.get_children():
		if child is MeshInstance3D:
			for s in child.mesh.get_surface_count():
				if child.get_surface_override_material(s) is ShaderMaterial:
					applied += 1
	var profile: String = Distrito.gfx_profile()
	print("VISUAL12 SMOKE applied=", applied, " profile=", profile,
		" spots=", d.has_node("Spot_mystery_box"))
	quit(0 if applied > 20 and d.has_node("Spot_mystery_box") else 1)
