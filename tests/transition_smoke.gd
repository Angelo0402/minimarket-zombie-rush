extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var host:=Node.new()
	var old:=Node3D.new()
	var loader=(load("res://levels/level_transition.gd") as Script).new()
	root.add_child(host)
	root.add_child(loader)
	host.add_child(old)
	loader.finished.connect(func(scene: Node):
		var ok:bool=scene.name=="NextDistrict" and scene.has_node("EntryPosition") and host.get_child_count()==1 and not loader.visible
		print("PASS: loading overlay and asynchronous scene swap" if ok else "FAIL: scene swap")
		quit(0 if ok else 1)
	)
	loader.open_level("Próximo distrito","res://tests/transition_target.tscn",host,old)
	if not loader.visible or old.get_parent()!=host:
		quit(1)
