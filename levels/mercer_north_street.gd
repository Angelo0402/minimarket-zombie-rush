extends RefCounted
## Continuous D1-only street pocket. Coordinate ranges are shared by
## rendering, swept movement, player/actor shots and authored visibility.
const END_Z:=80.0
# Virtual waist-level movement sill only; projectiles use actual boards.
const WINDOW_CROSSING:=AABB(Vector3(5.79,0.25,73.21),Vector3(1.92,1.1,0.28))
const WAYPOINTS:=[Vector2(0,61.35),Vector2(0,64.45),Vector2(0,67.40),Vector2(-5.1,68.10),Vector2(5.1,68.10),Vector2(-5.1,76.90),Vector2(5.1,76.90),Vector2(6.75,69.72),Vector2(6.75,71.35),Vector2(4.10,70.0),Vector2(4.10,74.1)]
const SOLIDS:=[
	AABB(Vector3(-3.24,0,63.37),Vector3(0.42,3.6,3.22)),
	AABB(Vector3(2.82,0,63.37),Vector3(0.42,3.6,3.22)),
	AABB(Vector3(-9.42,0,66.13),Vector3(6.60,3.5,0.42)),
	AABB(Vector3(2.82,0,66.13),Vector3(6.60,3.5,0.42)),
	AABB(Vector3(-9.42,0,66.13),Vector3(0.46,3.8,14.39)),
	AABB(Vector3(8.96,0,66.13),Vector3(0.46,3.8,14.39)),
	AABB(Vector3(-9.42,0,80.22),Vector3(18.84,4.8,0.42)),
	# Attached loading shed. South personnel door faces the street; the
	# opposite loading window is a separate guarded ingress, not a shortcut.
	AABB(Vector3(4.70,0,70.47),Vector3(0.25,3.35,3.02)),
	AABB(Vector3(8.46,0,70.47),Vector3(0.25,3.35,3.02)),
	AABB(Vector3(4.70,0,70.47),Vector3(1.24,3.35,0.28)),
	AABB(Vector3(7.56,0,70.47),Vector3(1.15,3.35,0.28)),
	AABB(Vector3(5.94,2.46,70.47),Vector3(1.62,0.89,0.28)),
	AABB(Vector3(4.70,0,73.21),Vector3(1.09,3.35,0.28)),
	AABB(Vector3(7.71,0,73.21),Vector3(1.00,3.35,0.28)),
	AABB(Vector3(5.79,0,73.21),Vector3(1.92,0.20,0.28)),
	AABB(Vector3(5.79,2.40,73.21),Vector3(1.92,0.95,0.28)),
	AABB(Vector3(4.70,3.35,70.47),Vector3(4.01,0.18,3.02)),
]
static func build(g:Node3D)->Node3D:
	var street:=Node3D.new()
	street.name="MercerNorthStreet"
	g.add_child(street)
	var tarmac:Material=g.mat(Color("#313743"),0.59,0.0,0.23)
	var concrete:Material=g.mat(Color("#46434b"),0.92)
	var wear:Material=g.mat(Color("#68606a"),0.96)
	var gutter:Material=g.mat(Color("#202a38"),0.83)
	g.box(street,Vector3(0,-0.164,64.72),Vector3(5.90,0.22,4.56),tarmac)
	g.box(street,Vector3(0,-0.163,73.30),Vector3(18.75,0.22,14.62),tarmac)
	for boundary:AABB in SOLIDS:
		g.box(street,boundary.get_center(),boundary.size,concrete)
		g.map_boxes.append(boundary)
	# Noninteractive trim marks a loading shed instead of a blank partition.
	var iron:Material=g.mat(Color("#26333d"),0.73,0.0,0.25)
	var lamp_lens:Material=g.mat(Color("#d29b65"),0.67,0.52)
	for jamb_x in [5.71,7.79]:
		g.box(street,Vector3(jamb_x,1.30,73.52),Vector3(0.13,2.36,0.12),iron)
	g.box(street,Vector3(6.75,2.50,73.56),Vector3(2.36,0.19,0.31),iron)
	g.box(street,Vector3(6.75,0.16,73.54),Vector3(2.08,0.12,0.27),iron)
	g.box(street,Vector3(6.75,3.43,71.98),Vector3(4.12,0.16,3.15),iron)
	g.box(street,Vector3(6.75,2.72,70.41),Vector3(1.76,0.12,0.18),iron)
	g.box(street,Vector3(6.75,2.70,70.30),Vector3(0.27,0.046,0.065),lamp_lens)
	g.box(street,Vector3(4.63,1.50,71.07),Vector3(0.10,3.02,0.12),iron)
	for side in [-1.0,1.0]:
		g.box(street,Vector3(8.53*side,-0.067,73.33),Vector3(0.72,0.10,13.36),wear)
		g.box(street,Vector3(8.10*side,-0.045,73.33),Vector3(0.12,0.06,13.36),gutter)
		for i in range(6):
			g.box(street,Vector3(8.71*side,0.77,67.54+2.22*float(i)),Vector3(0.14,1.55,0.12),wear)
	for i in range(5):
		g.box(street,Vector3(-2.0+float(i),-0.044,67.7),Vector3(0.57,0.012,0.22),wear)
	return street
