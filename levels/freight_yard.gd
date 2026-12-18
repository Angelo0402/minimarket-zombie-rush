extends RefCounted

const WET_PATCHES := preload("res://levels/freight_wet.gdshader")

# Freight perimeter is decoration outside the standard district bounds.
# Traversable matte ground: x ±7.3, z -7.3..19.4. No new pursuit obstacles.
static func build(game: Node3D, world: WorldEnvironment) -> void:
	var env: Environment = world.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#222b42")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a2b4d5")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color("#43506b")
	env.fog_density = 0.011
	env.fog_sky_affect = 0.3

	var ground:Material = game.mat(Color("#313746"),0.78)
	var apron:Material = game.mat(Color("#393f4e"),0.82)
	var tire:Material = game.mat(Color("#272d37"),0.87)
	var paint:Material = game.mat(Color("#a68658"),0.70,0.12)
	var white:Material = game.mat(Color("#9aa3a8"),0.77,0.12)
	var steel:Material = game.mat(Color("#343845"),0.64)
	var dark:Material = game.mat(Color("#242a39"),0.63)
	var amber:Material = game.mat(Color("#ffc179"),0.35,1.6)
	var rusty:Material = game.mat(Color("#8d4d40"),0.62)
	var rusty_ribs:Material = game.mat(Color("#a4654d"),0.60)
	var olive:Material = game.mat(Color("#596b58"),0.61)
	var olive_ribs:Material = game.mat(Color("#79836a"),0.59)
	var navy:Material = game.mat(Color("#455773"),0.63)
	var navy_ribs:Material = game.mat(Color("#65758b"),0.58)

	game.box(game,Vector3(0,-0.14,5.85),Vector3(20.1,0.23,30.55),ground)
	game.box(game,Vector3(0,-0.018,5.9),Vector3(7.7,0.035,29.9),apron)
	# Weathered loading markings and dark tire rub across the unobstructed apron.
	for i in range(18):
		var z := -6.7 + float(i)*1.48
		for side in [-1.0,1.0]:
			if (i+(1 if side>0.0 else 0))%7 != 4:
				game.box(game,Vector3(side*3.92,0.009,z),Vector3(0.105,0.014,0.85+0.16*float(i%3)),paint)
		if i%3==0:
			game.box(game,Vector3(float(i%5)*0.39-1.42,0.002,z),Vector3(0.46,0.006,0.47),tire)
	for side in [-1.0,1.0]:
		for index in range(2):
			var z := 7.3+float(index)*6.8
			game.box(game,Vector3(side*5.55,0.008,z),Vector3(3.02,0.015,0.075),white)
			game.box(game,Vector3(side*6.94,0.008,z+1.35),Vector3(0.075,0.015,2.75),white)
		for i in range(3):
			var stripe: Node3D = game.box(game,Vector3(side*(0.68+float(i)*0.35),0.012,5.65),Vector3(0.32,0.018,0.19),paint)
			stripe.rotation.y = side*0.38

	# Three box profiles per side give a distinctive silhouette without touching gameplay.
	_container(game,Vector3(-8.90,0,9.8),2.26,6.45,rusty,rusty_ribs,steel)
	_container(game,Vector3(-8.90,2.35,8.66),2.18,5.26,navy,navy_ribs,steel)
	_container(game,Vector3(-8.90,0,-0.1),2.22,6.47,olive,olive_ribs,steel)
	_container(game,Vector3(8.93,0,11.43),2.25,5.65,navy,navy_ribs,steel)
	_container(game,Vector3(8.93,0,0.3),2.25,7.5,rusty,rusty_ribs,steel)
	_container(game,Vector3(8.93,2.35,-1.03),2.20,5.7,olive,olive_ribs,steel)
	for side in [-1.0,1.0]:
		var x:float = 7.95*float(side)
		# Outboard steel bollards and lamps stay beyond playable camera boundaries.
		for z in [5.7,15.4]:
			game.box(game,Vector3(x,0.40,z),Vector3(0.17,0.80,0.17),dark)
			game.box(game,Vector3(x,0.69,z),Vector3(0.20,0.15,0.20),paint)
	# Loading dock end wall and framing, beyond north playable limit.
	game.box(game,Vector3(0,1.83,-8.9),Vector3(16.0,3.65,0.5),dark)
	game.box(game,Vector3(0,3.63,-8.59),Vector3(16.3,0.31,0.55),steel)
	for i in range(3):
		var x:= -4.55+float(i)*4.55
		game.box(game,Vector3(x,1.27,-8.54),Vector3(2.87,2.55,0.15),navy)
		for rib in range(5):
			game.box(game,Vector3(x,0.42+float(rib)*0.35,-8.43),Vector3(2.67,0.056,0.09),navy_ribs)
		game.box(game,Vector3(x,2.86,-8.43),Vector3(0.51,0.13,0.13),amber)
	game.box(game,Vector3(0,4.17,-8.56),Vector3(5.85,0.71,0.26),dark)
	game.box(game,Vector3(0,3.83,-8.38),Vector3(5.79,0.055,0.09),amber)
	game.block_sign("FREIGHT YARD",Vector3(0,4.18,-8.34),Color("#ffe1a7"))
	game.block_sign("LOADING 02",Vector3(-7.58,2.62,13.05),Color("#f7cc91"))
	game.block_sign("CARGO 05",Vector3(7.61,2.74,14.30),Color("#d9e4f3"))

	var visual := Node3D.new()
	visual.name = "FreightLightPools"
	game.add_child(visual)
	_flood(game,visual,Vector3(-8.05,0,12.3),Vector3(-4.25,0,11.4),steel,amber)
	_flood(game,visual,Vector3(8.09,0,6.55),Vector3(4.58,0,5.1),steel,amber)
	_flood(game,visual,Vector3(-8.01,0,-4.8),Vector3(-3.3,0,-4.4),steel,amber)
	var gloss := MeshInstance3D.new()
	gloss.name = "IsolatedWetHighlightPatches"
	var plate := PlaneMesh.new()
	plate.size = Vector2(14.9,26.6)
	gloss.mesh = plate
	gloss.position = Vector3(0,0.020,6.0)
	gloss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mask := ShaderMaterial.new()
	mask.shader = WET_PATCHES
	gloss.material_override = mask
	visual.add_child(gloss)

static func _container(game:Node3D, anchor:Vector3, w:float, length:float, shell:Material, raised:Material, steel:Material) -> void:
	game.box(game,anchor+Vector3(0,1.16,0),Vector3(w,2.30,length),shell)
	game.box(game,anchor+Vector3(0,2.27,0),Vector3(w+0.10,0.15,length+0.12),steel)
	game.box(game,anchor+Vector3(0,0.13,0),Vector3(w+0.08,0.15,length+0.11),steel)
	for side in [-1.0,1.0]:
		for end in [-1.0,1.0]:
			game.box(game,anchor+Vector3(side*(w/2.0-0.055),1.18,end*(length/2.0-0.056)),Vector3(0.12,2.25,0.13),steel)
		for i in range(8):
			var z := (float(i)-3.5)*length/8.4
			game.box(game,anchor+Vector3(side*w/2.0,1.18,z),Vector3(0.08,1.97,0.09),raised)
	for bar in [-0.36,0.36]:
		game.box(game,anchor+Vector3(bar,1.17,length/2.0+0.043),Vector3(0.045,1.85,0.07),steel)

static func _flood(game:Node3D, visual:Node3D, base:Vector3, target:Vector3, steel:Material, amber:Material) -> void:
	var lamp_head := base+Vector3(0,4.55,0)
	game.box(game,base+Vector3(0,2.13,0),Vector3(0.18,4.28,0.18),steel)
	game.box(game,lamp_head-Vector3(0,0.15,0),Vector3(0.78,0.28,0.38),steel)
	game.box(game,lamp_head+Vector3(0,0,0.11),Vector3(0.66,0.15,0.16),amber)
	var light := SpotLight3D.new()
	light.position=lamp_head
	light.light_color=Color("#ffb36d")
	light.light_energy=9.6
	light.spot_range=13.4
	light.spot_angle=48.0
	light.spot_angle_attenuation=0.90
	visual.add_child(light)
	light.look_at(target,Vector3.BACK)
