extends RefCounted

const ReferenceSky=preload("res://lighting/reference_rooftop_sky.gdshader")
const ReferenceTile=preload("res://lighting/reference_rooftop_tile.gdshader")

# District 8. Standard no-fall arena (x ±7.3 / z -7.3..19.4).
# All solid-looking relay hardware remains outside traversal bounds.
static func build(game: Node3D, world: WorldEnvironment) -> void:
	var env: Environment = world.environment
	var sky_mat:=ShaderMaterial.new()
	sky_mat.shader=ReferenceSky
	var sky:=Sky.new()
	sky.sky_material=sky_mat
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cec2fb")
	env.ambient_light_energy = 0.83
	env.fog_enabled = true
	env.fog_light_color = Color("#6f447c")
	env.fog_density = 0.010
	env.fog_sky_affect = 0.18
	
	var roof:=ShaderMaterial.new()
	roof.shader=ReferenceTile
	var roof_tile:Material = game.mat(Color("#705e84"),0.82)
	var roof_seam:Material = game.mat(Color("#4a3859"),0.78)
	var edge:Material = game.mat(Color("#69516e"),0.65)
	var lip:Material = game.mat(Color("#8995a5"),0.68,0.15)
	var dark:Material = game.mat(Color("#283245"),0.70)
	var metal:Material = game.mat(Color("#596775"),0.62)
	var caution:Material = game.mat(Color("#d9a565"),0.67,0.12)
	var fuse:Material = game.mat(Color("#70d1e9"),0.46,0.92)
	var amber:Material = game.mat(Color("#ffd391"),0.46,0.93)
	var cool:Material = game.mat(Color("#aed9eb"),0.49,0.54)
	var city0:Material = game.mat(Color("#30205d"),0.81)
	var city1:Material = game.mat(Color("#382968"),0.80)
	var city2:Material = game.mat(Color("#50327f"),0.81)
	var windows:Material = game.mat(Color("#f0ba79"),0.61,0.53)
	var windows_cool:Material = game.mat(Color("#78a9cb"),0.61,0.40)
	
	game.box(game,Vector3(0,-1.48,6.05),Vector3(16.92,2.64,28.76),dark)
	game.box(game,Vector3(0,-0.098,6.05),Vector3(16.4,0.18,28.1),roof)
	# Service lanes and roof membrane joints are flat, with no collision edges.
	for side in [-1.0,1.0]:
		var x:float=4.83*float(side)
		game.box(game,Vector3(x,0.003,6.1),Vector3(2.49,0.012,26.15),roof_tile)
		for k in range(16):
			var z:float= -6.4+float(k)*1.62
			if k%6!=4:
				game.box(game,Vector3(x-float(side)*1.30,0.012,z),Vector3(0.072,0.015,0.91),caution)
		for k in range(6):
			var z:float= -4.4+float(k)*4.11
			game.box(game,Vector3(x,0.014,z),Vector3(2.47,0.012,0.043),roof_seam)
		# Low safety parapets clearly trace the edge in either camera.
		var p:float=7.78*float(side)
		game.box(game,Vector3(p,0.19,6.05),Vector3(0.62,0.39,28.0),edge)
		game.box(game,Vector3(p,0.43,6.05),Vector3(0.71,0.090,28.1),lip)
		for z in [-6.7,0.5,7.5,14.4,19.05]:
			game.box(game,Vector3(p,0.51,z),Vector3(0.66,0.14,0.29),amber if side<0.0 else cool)
		# Outboard utility alcoves add identity but never enter the playable roof.
		_hvac(game,Vector3(8.64*float(side),0.0,10.4 if side<0.0 else 6.1),dark,metal,roof_seam,cool)
		_hvac(game,Vector3(8.64*float(side),0.0,2.5 if side<0.0 else 14.2),dark,metal,roof_seam,cool)
	for z in [-7.95,20.10]:
		game.box(game,Vector3(0,0.19,z),Vector3(16.08,0.40,0.59),edge)
		game.box(game,Vector3(0,0.43,z),Vector3(16.18,0.080,0.68),lip)
	for k in range(8):
		var x:=float(k)*0.83-2.9
		game.box(game,Vector3(x,0.012,7.15),Vector3(0.38,0.013,0.062),caution)
	_paint_label(game,"⇦ WEST SERVICE",Vector3(-4.82,0.035,17.35),Color("#efc996"),0.0082)
	_paint_label(game,"EAST SERVICE ⇨",Vector3(4.82,0.035,17.35),Color("#a9def2"),0.0082)
	
	var relay := Vector3(0,0,-8.83)
	game.box(game,relay+Vector3(0,1.78,0),Vector3(3.94,3.56,1.20),dark)
	game.box(game,relay+Vector3(0,3.59,0),Vector3(4.14,0.21,1.36),metal)
	game.box(game,relay+Vector3(0,3.83,0.73),Vector3(4.80,0.55,0.19),edge)
	game.box(game,relay+Vector3(0,3.52,0.84),Vector3(4.75,0.047,0.061),fuse)
	game.block_sign("ROOFTOP RELAY",relay+Vector3(0,3.84,0.85),Color("#c9f4ff"))
	for k in range(4):
		var x:=float(k)*0.79-1.18
		game.box(game,relay+Vector3(x,1.64,0.65),Vector3(0.62,1.90,0.14),metal)
		game.box(game,relay+Vector3(x,2.16,0.75),Vector3(0.34,0.17,0.07),fuse if k!=2 else amber)
		game.box(game,relay+Vector3(x,1.20,0.74),Vector3(0.053,0.54,0.063),dark)
	for side in [-1.0,1.0]:
		var x:float=2.93*float(side)
		game.box(game,relay+Vector3(x,2.81,-0.35),Vector3(0.12,5.23,0.12),dark)
		for y in [4.05,4.61,5.15]:
			game.box(game,relay+Vector3(x,y,-0.35),Vector3(0.58,0.085,0.12),metal)
		game.box(game,relay+Vector3(x,5.48,-0.35),Vector3(0.21,0.14,0.21),amber)
	# Snow/rainless, stable lighting: practical steel blue and amber work lights.
	game.lamp(Vector3(-7.20,2.52,14.4),Color("#ffc285"),4.9,8.3)
	game.lamp(Vector3(7.20,2.48,8.0),Color("#ffc279"),4.5,9.1)
	game.lamp(Vector3(0.0,2.65,-6.35),Color("#e2a5ff"),3.05,9.3)
	_skyline(game,city0,city1,city2,windows,windows_cool)
	_edge_decor(game,dark,amber)

static func _hvac(game:Node3D, n:Vector3, dark:Material, metal:Material, seam:Material, blue:Material) -> void:
	game.box(game,n+Vector3(0,0.51,0),Vector3(1.24,0.96,2.10),dark)
	game.box(game,n+Vector3(0,1.04,0),Vector3(1.32,0.14,2.18),metal)
	for z in [-0.56,0.56]:
		game.box(game,n+Vector3(0,1.14,z),Vector3(0.83,0.04,0.77),seam)
		for k in range(3):
			game.box(game,n+Vector3(0,1.17,z+float(k)*0.14-0.14),Vector3(0.53,0.025,0.05),metal)
	game.box(game,n+Vector3(0.1,0.75,1.07),Vector3(0.28,0.10,0.042),blue)

static func _paint_label(game:Node3D, words:String, at:Vector3, tint:Color, scale:float) -> void:
	var label:=Label3D.new()
	label.position=at
	label.rotation.x=-PI*0.5
	label.font_size=47
	label.pixel_size=scale
	label.modulate=tint
	label.outline_size=3
	label.text=words
	game.add_child(label)

static func _skyline(game:Node3D, dark:Material, middle:Material, bright:Material, warm:Material, cool:Material) -> void:
	# No meshes below/beyond the playable deck affect its collision or chase routes.
	# Nearest facades are far enough to let a top-down player see a clean dark gap.
	var x_index:=0
	for x in [-36.0,-27.0,-17.4,-9.2,0.4,11.3,20.1,28.2,37.3]:
		var h:float=11.5+float((x_index*7+2)%8)*1.43
		var z:float=-27.8-float(x_index%3)*5.2
		var w:float=5.35+float(x_index%3)*0.85
		var y:float=-11.9+h*0.5
		_tower(game,Vector3(float(x),y,z),Vector3(w,h,6.1),[dark,middle,bright][x_index%3],warm,cool,x_index)
		x_index+=1
	for side in [-1.0,1.0]:
		for i in range(4):
			var x:float=float(side)*(19.5+float(i%2)*6.1)
			var z:float=-10.0+float(i)*11.8
			var h:float=14.9+float((i*5)%7)*1.28
			_tower(game,Vector3(x,-14.9+h*0.5,z),Vector3(5.5,h,5.8),middle,warm,cool,i+4)

static func _tower(game:Node3D, at:Vector3, dim:Vector3, body:Material, warm:Material, cool:Material, seed:int) -> void:
	# Visual horizon only, parent below a holder so these never register map AABBs.
	var tower:=Node3D.new()
	game.add_child(tower)
	tower.position=at
	game.box(tower,Vector3.ZERO,dim,body)
	game.box(tower,Vector3(0,dim.y*0.5+0.12,0),Vector3(dim.x+0.27,0.25,dim.z+0.25),body)
	if seed%3==0:
		game.box(tower,Vector3(0.2,dim.y*0.5+1.06,0),Vector3(0.18,2.02,0.19),body)
		game.box(tower,Vector3(0.2,dim.y*0.5+2.14,0),Vector3(0.18,0.12,0.21),warm)
	for row in range(5):
		for col in range(3):
			if (row*11+col*3+seed*5)%8>=3:
				continue
			var wx:=float(col-1)*dim.x*0.23
			var wy:=dim.y*0.41-float(row)*1.52
			game.box(tower,Vector3(wx,wy,dim.z*0.5+0.014),Vector3(dim.x*0.115,0.33,0.04),warm if (row+seed)%2==0 else cool)

static func _edge_decor(game:Node3D,dark:Material,amber:Material) -> void:
	var edge_art:=Node3D.new()
	game.add_child(edge_art)
	edge_art.name="ReferenceRoofEdgeArt"
	var orange:Material=game.mat(Color("#f07128"),0.75,0.22)
	var white:Material=game.mat(Color("#fff4c8"),0.73,0.32)
	var timber:Material=game.mat(Color("#ad6736"),0.85)
	for n in [Vector3(-7.59,0,3.6),Vector3(-7.53,0,5.2),Vector3(7.55,0,12.1),Vector3(7.52,0,13.05)]:
		game.box(edge_art,n+Vector3(0,0.032,0),Vector3(0.35,0.065,0.35),dark)
		for j in range(5):
			var width:=0.28-float(j)*0.045
			game.box(edge_art,n+Vector3(0,0.11+float(j)*0.077,0),Vector3(width,0.08,width),white if j==2 else orange)
	for x in [-7.60,7.60]:
		var pos:=Vector3(x,0.0,11.3 if x<0.0 else 2.55)
		game.box(edge_art,pos+Vector3(0,1.68,0),Vector3(0.11,3.36,0.11),dark)
		game.box(edge_art,pos+Vector3(0,3.30,0.13),Vector3(0.29,0.18,0.43),dark)
		game.box(edge_art,pos+Vector3(0,3.18,0.14),Vector3(0.23,0.08,0.32),amber)
		var crate:=pos+Vector3(0,0,2.74 if x<0.0 else -1.17)
		game.box(edge_art,crate+Vector3(0,0.22,0),Vector3(0.54,0.44,0.65),timber)
		var brace:MeshInstance3D=game.box(edge_art,crate+Vector3(0,0.225,0.34),Vector3(0.08,0.46,0.025),dark)
		brace.rotation.z=-0.57
