extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fx := root.get_node_or_null("AtmosphereFx")
	var renderer := str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	var game = (load("res://open_world.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(12):
		await process_frame
	var ok: bool = fx != null and renderer == "mobile"
	if fx:
		fx.set_effect("sss", true)
		fx.set_effect("reflect", true)
		fx.set_effect("caustics", true)
		fx.set_effect("fog", true)
		fx.set_quality(0)
		await process_frame
		await process_frame
		var status: Dictionary = fx.status()
		ok = ok and status.renderer == "mobile" and status.sss and status.fog and status.reflect
		ok = ok and int(status.skinned) > 0 and int(status.shafts) > 0 and bool(status.wet_sheet)
		preload("res://levels/riverfront_extension.gd").build(game)
		fx.set_effect("caustics", true)
		await process_frame
		await process_frame
		status = fx.status()
		ok = ok and int(status.caustic_meshes) > 0
		fx.set_quality(1)
		await process_frame
		await process_frame
		status = fx.status()
		ok = ok and int(status.quality) == 1 and bool(status.planar)
		fx.set_effect("sss", false)
		fx.set_effect("sss", true)
		print("ATMOSPHERE_FX ", status)
	ok = ok and is_instance_valid(game) and game.has_node("AtmosphereFx")
	print("ATMOSPHERE_FX_SMOKE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
