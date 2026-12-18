extends RefCounted
## A corner of the first district, not a separate mode or a second wave counter.
## A low packing stack gates an optional shorter lane, leaving both sides passable.
const STACK_CENTER := Vector3(1.62, 0.64, 2.95)
const STACK_SIZE := Vector3(1.45, 1.28, 0.80)
const VOLUME := AABB(STACK_CENTER - STACK_SIZE * 0.5, STACK_SIZE)
const LANES := [
	Vector3(-1.70, 0, -5.50),
	Vector3(0.48, 0, -7.00),
	Vector3(2.42, 0, -5.00),
	Vector3(-3.05, 0, -2.82),
	Vector3(3.42, 0, 0.24),
]
var hp := 2
var stack: Node3D

func build(game: Node3D) -> void:
	stack = Node3D.new()
	stack.name = "BreakablePackingStack"
	stack.position = STACK_CENTER
	game.add_child(stack)
	game.map_boxes.append(VOLUME)
	var carton: Material = game.mat(Color("#b57a4a"))
	var edge: Material = game.mat(Color("#5e3b25"))
	var tape: Material = game.mat(Color("#e5bd7f"))
	game.box(stack, Vector3.ZERO, STACK_SIZE, carton)
	for x in [-0.67, 0.67]:
		for z in [-0.408, 0.408]:
			game.box(stack, Vector3(x, 0, z), Vector3(0.09, 1.28, 0.035), edge)
	for y in [-0.49, 0.0, 0.49]:
		for z in [-0.415, 0.415]:
			game.box(stack, Vector3(0, y, z), Vector3(1.44, 0.06, 0.04), edge)
	for z in [-0.421, 0.421]:
		game.box(stack, Vector3(0, 0.04, z), Vector3(0.20, 1.20, 0.045), tape)
	game.box(stack, Vector3(0, 0.65, 0), Vector3(0.20, 0.025, 0.80), tape)

func shot(game: Node3D, amount: int) -> void:
	if hp <= 0:
		return
	hp = maxi(0, hp - amount)
	if hp == 0:
		game.map_boxes.erase(VOLUME)
		stack.hide()
		stack.queue_free()

func crosses_stack(from: Vector3, to: Vector3) -> bool:
	if hp <= 0:
		return false
	var low := from + Vector3.UP * (0.60 - from.y)
	var high := to + Vector3.UP * (0.60 - to.y)
	return VOLUME.grow(0.28).has_point(high) or VOLUME.grow(0.28).intersects_segment(low, high) != null

func constrain(from: Vector3, to: Vector3) -> Vector3:
	if not crosses_stack(from, to):
		return to
	var x_slide := Vector3(to.x, to.y, from.z)
	var z_slide := Vector3(from.x, to.y, to.z)
	var x_open := not crosses_stack(from, x_slide)
	var z_open := not crosses_stack(from, z_slide)
	if x_open and z_open:
		return x_slide if from.distance_squared_to(x_slide) > from.distance_squared_to(z_slide) else z_slide
	return x_slide if x_open else z_slide if z_open else from

func preferred_site(game: Node3D) -> Vector3:
	if game.player.position.z >= 7.75:
		return Vector3.INF
	for i in LANES.size():
		var site: Vector3 = LANES[(game.horde_spawned + i) % LANES.size()]
		if game.horde_site_clear(site):
			return site
	return Vector3.INF
