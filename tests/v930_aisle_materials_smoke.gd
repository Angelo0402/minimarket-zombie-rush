extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var aisle := g.get_node_or_null("ReferenceMarketArt") as Node3D
	if not aisle or g.district != 1:
		quit(1)
		return
	var lights: Array = []
	for n in g.find_children("*","Light3D",true,false):
		var l := n as Light3D
		lights.append([l.global_transform,l.light_color,l.light_energy,l.shadow_enabled])
	var boxes: Array = g.map_boxes
	var geometry: Array = []
	for n in aisle.get_children():
		if n is MultiMeshInstance3D:
			var transforms: Array = []
			for i in n.multimesh.instance_count:
				transforms.append(n.multimesh.get_instance_transform(i))
			geometry.append([n.name,n.cast_shadow,n.visible,transforms])
	var window_ok: bool = is_instance_valid(g.d1_boarded_entry) and g.d1_boarded_entry.boards == 3
	print("AISLE_STRUCTURE=",JSON.stringify([boxes.size(),hash(var_to_bytes(boxes)),geometry.size(),hash(var_to_bytes(geometry)),lights.size(),hash(var_to_bytes(lights)),window_ok,g.camera.fov,g.grenades]))
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var mm := aisle.get_node_or_null("VM_edge") as MultiMeshInstance3D
	var p := aisle.get_node_or_null("VM_label") as MultiMeshInstance3D
	var l := aisle.get_node_or_null("VM_cyan") as MultiMeshInstance3D
	var k := aisle.get_node_or_null("VM_cooler_kick_led") as MultiMeshInstance3D
	if not mm or not p or not l or not k:
		quit(2)
		return
	var metal := mm.material_override as StandardMaterial3D
	var paper := p.material_override as StandardMaterial3D
	var led := l.material_override as StandardMaterial3D
	var kick := k.material_override as StandardMaterial3D
	var applied := is_equal_approx(metal.metallic,0.16) and is_equal_approx(metal.roughness,0.60) and not metal.emission_enabled and is_equal_approx(paper.roughness,0.88) and not paper.emission_enabled
	var original_glow := led.emission_enabled and is_equal_approx(led.emission_energy_multiplier,1.08) and kick.emission_enabled and is_equal_approx(kick.emission_energy_multiplier,1.1)
	print("AISLE_MATERIAL=", applied," original_glow=",original_glow)
	quit(0 if window_ok and original_glow and (baseline or applied) else 1)
