extends SceneTree
## Visual2 luz PRUEBA: real district-1 gameplay, interior shoulder view toward
## the doorway (photo framing: shelves left, coolers right, OPEN + rain door).
## Asserts the interior night grade exists and adds no shadow-casting lights.
var dir := "/tmp"
var frame_no := 0

func shot(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/visual2_luz_%s_%03d.png" % [dir, tag, frame_no])
	frame_no += 1

func _initialize() -> void:
	root.size = Vector2i(1170, 540)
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
	# Interior, facing the doorway (+z): photo composition.
	g.player.position = Vector3(0.7, 0, 0.6)
	g.yaw = PI - 0.10
	g.pitch = -0.06
	g.move_camera()
	for i in range(50):
		await process_frame
		if i % 12 == 0: shot("interior")
	# Slight step toward the door so the wet-tile streaks read at floor level.
	g.player.position = Vector3(0.4, 0, 3.4)
	g.yaw = PI + 0.14
	g.pitch = -0.22
	g.move_camera()
	for i in range(36):
		await process_frame
		if i % 12 == 0: shot("doorway")

	var sign: Node = g.get_node_or_null("InteriorOpenNeon")
	var label: Label3D = sign.get_node_or_null("OpenLabel") if sign else null
	var red_ok := label != null and label.modulate.r > 0.8 and label.modulate.g < 0.45
	var door_light: OmniLight3D = g.get_node_or_null("StreetWetLook/DoorwayCyanGlow")
	var cyan_ok := door_light != null and door_light.light_color.b > door_light.light_color.r \
		and not door_light.shadow_enabled
	var shadow_lights := 0
	var total_lights := 0
	var stack: Array[Node] = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Light3D:
			total_lights += 1
			if (n as Light3D).shadow_enabled:
				shadow_lights += 1
		for c in n.get_children():
			stack.append(c)
	var env_node: WorldEnvironment = null
	for c in g.get_children():
		if c is WorldEnvironment:
			env_node = c
	var grade_ok := env_node != null and env_node.environment.adjustment_enabled \
		and env_node.environment.adjustment_contrast > 1.05
	var ok := red_ok and cyan_ok and grade_ok and shadow_lights == 0
	print("VISUAL2_LUZ ", "PASS" if ok else "FAIL", " frames=", frame_no,
		" red_open=", red_ok, " doorway_cyan=", cyan_ok,
		" grade=", grade_ok, " lights=", total_lights,
		" shadow_lights=", shadow_lights, " actors=", g.wave_actors.size())
	quit(0 if ok else 1)
