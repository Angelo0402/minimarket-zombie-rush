extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for i in 12:
		await process_frame
	var fx = root.get_node("AtmosphereFx")
	preload("res://levels/riverfront_extension.gd").build(game)
	fx.set_effect("reflect", true)
	fx.set_effect("caustics", true)
	fx.set_effect("fog", true)
	var overlays = [fx._sheet, fx._root.get_node("Caustics").get_child(0), fx._root.get_node("FogShafts").get_child(0)]
	var ok := true
	var sources = [fx._find_wet(game), instance_from_id(overlays[1].get_meta("source_id")), null]
	for lamp in game.find_children("*", "Light3D", true, false):
		if lamp.visible and lamp.light_energy >= 0.4 and not (lamp is DirectionalLight3D):
			sources[2] = lamp
			break
	for i in overlays.size():
		var overlay = overlays[i]
		var src: Node3D = sources[i]
		var parent: Node3D = src.get_parent_node_3d()
		var was_visible := parent.visible
		parent.hide()
		ok = ok and not overlay.is_visible_in_tree()
		parent.show()
		ok = ok and overlay.visible == src.is_visible_in_tree()
		parent.visible = was_visible
	var water: Node3D = sources[1]
	water.free()
	await process_frame
	await process_frame
	ok = ok and not is_instance_valid(overlays[1])
	print("FX_SOURCE_VISIBILITY_SMOKE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
