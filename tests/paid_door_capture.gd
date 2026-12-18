extends SceneTree
## Capture PRUEBA: squad spawn markers + paid door closed -> open.
const CoopMap := preload("res://coop/coop_map.tscn")
func _initialize() -> void:
	root.size = Vector2i(1170, 540)
	var map = CoopMap.instantiate()
	root.add_child(map)
	await map.map_ready
	var out := OS.get_cmdline_user_args()
	var dir := out[0] if out.size() > 0 else "/tmp"
	for i in 18:
		await process_frame
		root.get_texture().get_image().save_png("%s/door_%02d.png" % [dir, i])
	map.paid_door.earn(1, 600, "capture:kill")
	var r: Dictionary = map.paid_door.buy(1, "gate_a", "capture:buy", true)
	print("CAPTURE buy=", r, " markers=", map.spawn_markers.size())
	for i in range(18, 54):
		await process_frame
		root.get_texture().get_image().save_png("%s/door_%02d.png" % [dir, i])
	print("CAPTURE RESULT ", "PASS" if r.ok and map.paid_door.is_open("gate_a") else "FAIL")
	quit(0 if r.ok else 1)
