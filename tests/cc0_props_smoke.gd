extends SceneTree
## Bloque4 Arte: props CC0 interior+exterior cargan, con malla, sin tapar puerta/carril.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var title: Node = (load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	title.play.pressed.emit()
	var g: Node = null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district") == 1:
			g = current_scene
			break
		await process_frame
	if not is_instance_valid(g):
		print("CC0PROPS FAIL launch")
		quit(1)
		return
	for i in range(900):
		if not g.intro_playing:
			break
		await process_frame
	var props: Node = g.get_node_or_null("Cc0Props")
	var total := 0
	var interior := 0
	var exterior := 0
	var with_mesh := 0
	var kinds := {}
	if props:
		for c in props.get_children():
			total += 1
			kinds[c.get_meta("cc0_kind")] = true
			if c.get_meta("exterior"):
				exterior += 1
			else:
				interior += 1
			if c.find_child("*", true, false) and _has_mesh(c):
				with_mesh += 1
	# Puerta (x -1.4..1.4, z 8.7..9.4) y carril central interior (|x|<2.2, z<8.5) libres.
	var door_clear := true
	if props:
		for c in props.get_children():
			var p: Vector3 = c.position
			if absf(p.x) < 1.6 and p.z > 8.4 and p.z < 9.8:
				door_clear = false
			if absf(p.x) < 2.2 and p.z < 8.5 and p.z > -5.0:
				door_clear = false
	var ok: bool = total >= 16 and interior >= 7 and exterior >= 8 and with_mesh == total and kinds.size() >= 7 and door_clear
	print("CC0PROPS total=", total, " interior=", interior, " exterior=", exterior, " mesh=", with_mesh, " kinds=", kinds.size(), " door_clear=", door_clear)
	print("CC0PROPS RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
func _has_mesh(n: Node) -> bool:
	if n is MeshInstance3D:
		return true
	for c in n.get_children():
		if _has_mesh(c):
			return true
	return false
