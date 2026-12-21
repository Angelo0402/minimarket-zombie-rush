extends SceneTree
## Real partida (district 1, wave mode) interior capture matching Angelo's
## reference photo: shelves left, drink coolers right, door/rain ahead.
## Asserts the photo-interior layer exists, adds no collision, and keeps the
## center fighting lane + door lane clear above floor-prop height.
var dir := "/tmp"
var frame_no := 0

func shot(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/visual2_%s_%03d.png" % [dir, tag, frame_no])
	frame_no += 1

func _initialize() -> void:
	root.size = Vector2i(960, 444)
	var out := OS.get_cmdline_user_args()
	if out.size() > 0: dir = out[0]
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g: Node = current_scene
	for i in range(40):
		await process_frame
	g.health = 100
	var boxes_before: int = g.map_boxes.size()
	# Photo angle: inside, shoulder cam facing the door (+z). Shelves (+x)
	# read left, coolers (-x) read right, doorway/rain center.
	g.player.position = Vector3(1.15, 0, -2.2)
	g.yaw = PI - 0.10
	g.pitch = -0.05
	g.move_camera()
	for i in range(50):
		await process_frame
		if i % 12 == 0: shot("photo")
	# Reverse aisle view toward checkout: density must not block the lane.
	g.player.position = Vector3(-0.6, 0, 4.6)
	g.yaw = 0.12
	g.pitch = -0.06
	g.move_camera()
	for i in range(40):
		await process_frame
		if i % 12 == 0: shot("aisle")
	var layer: Node = g.get_node_or_null("ShopReferenceProps/PhotoInteriorProps")
	var instances := 0
	var lane_violations := 0
	if layer:
		for child in layer.get_children():
			if child is MultiMeshInstance3D:
				var mm: MultiMesh = child.multimesh
				instances += mm.instance_count
				for i in range(mm.instance_count):
					var t := mm.get_instance_transform(i)
					var p := t.origin
					var top := p.y + absf(t.basis.y.length()) * 0.5
					# Tall props must stay out of the center lane and door lane.
					if top > 0.09 and p.y < 3.0 and absf(p.x) < 3.35 and p.z > -8.6 and p.z < 8.6:
						lane_violations += 1
	var ok: bool = layer != null and instances > 300 and lane_violations == 0 \
		and g.map_boxes.size() == boxes_before
	print("VISUAL2_INTERIOR ", "PASS" if ok else "FAIL", " frames=", frame_no,
		" instances=", instances, " lane_violations=", lane_violations,
		" map_boxes=", boxes_before, "->", g.map_boxes.size(),
		" actors=", g.wave_actors.size())
	quit(0 if ok else 1)
