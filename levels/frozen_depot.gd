extends RefCounted

# District 3 visual set. Geometry in the playable area remains outside ±5.4,
# apart from the flat yard markings. Center spawn and exit approaches stay open.
static func build(game: Node3D) -> void:
	var frost:Material=game.mat(Color("#8bb4d4"),0.83)
	var snow:Material=game.mat(Color("#c3dded"),0.90,0.09)
	var ice:Material=game.mat(Color("#6792b4"),0.43,0.04,0.14)
	var roof:Material=game.mat(Color("#2d5077"),0.62)
	var train:Material=game.mat(Color("#33699b"),0.48,0.03,0.18)
	var steel:Material=game.mat(Color("#213b54"),0.61)
	var glass:Material=game.mat(Color("#75d7f4"),0.31,0.28,0.10)
	var blue:Material=game.mat(Color("#a4e9ff"),0.49,0.74)
	var amber:Material=game.mat(Color("#f8d18d"),0.52,0.55)
	game.box(game,Vector3(0,-0.13,5.95),Vector3(15.6,0.23,28.7),frost)
	game.box(game,Vector3(-3.38,-0.017,6.0),Vector3(2.62,0.045,26.2),ice)
	game.box(game,Vector3(3.38,-0.017,6.0),Vector3(2.62,0.045,26.2),ice)
	for z in range(-6,19,3):
		for side in [-1.0,1.0]:
			game.box(game,Vector3(1.79*side,0.012,float(z)),Vector3(0.095,0.014,1.25),blue)
	# Inactive rail cars stand lengthwise to open two flanking foot lanes.
	for side in [-1.0,1.0]:
		var x:float=6.68*side
		var length:=9.35 if side<0.0 else 6.35
		var z:=4.65 if side<0.0 else 10.55
		game.box(game,Vector3(x,0.33,z),Vector3(2.00,0.31,length+0.18),steel)
		game.box(game,Vector3(x,1.46,z),Vector3(2.06,2.02,length),train)
		game.box(game,Vector3(x,2.58,z),Vector3(2.13,0.23,length+0.18),roof)
		game.box(game,Vector3(x,2.738,z),Vector3(2.02,0.085,length*0.93),snow)
		var inward:float=x-side*1.055
		game.box(game,Vector3(inward,0.94,z),Vector3(0.038,0.10,length*0.93),blue)
		for i in range(5):
			var wz:float=z+(float(i)-2.0)*length*0.17
			game.box(game,Vector3(inward,1.91,wz),Vector3(0.044,0.53,0.79),steel)
			game.box(game,Vector3(inward-side*0.027,1.91,wz),Vector3(0.036,0.40,0.63),glass)
		for end in [-1.0,1.0]:
			var pole_z:float=z+end*(length*0.50+0.65)
			game.box(game,Vector3(x,1.48,pole_z),Vector3(0.15,2.96,0.15),steel)
			game.box(game,Vector3(x-side*0.22,2.98,pole_z),Vector3(0.79,0.14,0.38),blue)
			game.lamp(Vector3(x-side*0.58,2.82,pole_z),Color("#85c8ff"),2.6,9.4)
		# Frost banks are decorative and stay out of traversal.
		for i in range(5):
			var bz:float=-5.7+float(i)*4.9
			game.box(game,Vector3(side*7.18,0.105,bz),Vector3(0.72,0.21,1.22+0.22*float(i%3)),snow)
	for i in range(5):
		var xb:float=-6.0+float(i)*3.0
		game.box(game,Vector3(xb,1.86,-8.60),Vector3(2.85,3.72,0.45),roof)
		game.box(game,Vector3(xb,2.84,-8.33),Vector3(1.20,0.20,0.09),blue)
		game.box(game,Vector3(xb,3.77,-8.59),Vector3(2.85,0.12,0.49),snow)
	game.block_sign("FROZEN DEPOT",Vector3(0,3.28,-8.28),Color("#d2ecff"))
	# Color separates the exit-side end from the approach; no raised barrier.
	for side in [-1.0,1.0]:
		game.box(game,Vector3(5.70*side,1.08,4.1),Vector3(0.11,2.16,0.11),steel)
		game.box(game,Vector3(5.70*side,2.18,4.1),Vector3(0.20,0.14,0.28),amber)
		game.lamp(Vector3(5.58*side,2.06,4.14),Color("#ffcb85"),2.0,6.4)
	preload("res://levels/interior_utility_detail.gd").frozen(game)
