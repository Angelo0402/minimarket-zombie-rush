extends RefCounted

static func build(game: Node3D, b: Node3D, prices: Dictionary) -> void:
	var wood: Material=game.mat(Color("#94542d"))
	var plank: Material=game.mat(Color("#bb7640"))
	var dark: Material=game.mat(Color("#553019"))
	var cream: Material=game.mat(Color("#ffe5af"),0.78,0.07)
	var gold: Material=game.mat(Color("#ffc557"),0.42,0.6)
	var amber: Material=game.mat(Color("#ff942e"),0.48,0.20)
	var red: Material=game.mat(Color("#ba382d"))
	var bright_red: Material=game.mat(Color("#eb6250"),0.7,0.13)
	var snow: Material=game.mat(Color("#eaf9ff"),0.91,0.32)
	var ice: Material=game.mat(Color("#b8d9ff"),0.75,0.10)
	var ink: Material=game.mat(Color("#213f62"),0.82,0.15)
	var navy: Material=game.mat(Color("#244167"))
	var cyan: Material=game.mat(Color("#54cdff"),0.70,0.54)
	var rose: Material=game.mat(Color("#f28be9"),0.62,0.53)
	# Textures are modeled as crisp raised color boards instead of stretching the reference screenshot.
	game.box(b,Vector3(0,0.52,0.00),Vector3(2.49,1.02,0.63),dark)
	for i in range(9):
		var x:=float(i-4)*0.28
		game.box(b,Vector3(x,0.51,0.329),Vector3(0.265,0.98,0.046),plank if i%3==1 else wood)
	game.box(b,Vector3(0,1.04,0.055),Vector3(2.65,0.13,0.87),plank)
	game.box(b,Vector3(0,1.38,-0.67),Vector3(3.23,2.42,0.15),dark)
	for i in range(8):
		var y:=0.50+float(i)*0.27
		game.box(b,Vector3(0,y,-0.578),Vector3(3.12,0.251,0.046),plank if i%3==2 else wood)
	for side in [-1.0,1.0]:
		var x:float=float(side)*1.57
		game.box(b,Vector3(x,1.34,-0.44),Vector3(0.20,2.68,0.25),dark)
		game.box(b,Vector3(x,1.78,0.34),Vector3(0.14,1.31,0.14),wood)
	game.box(b,Vector3(0,2.59,-0.55),Vector3(3.36,0.20,0.24),plank)
	for i in range(12):
		var x:float=float(i-5)*0.292-0.146
		var fabric:Material=red if (i >> 1)%2==0 else cream
		for j in range(4):
			var z:=float(j)*0.310-0.62
			var y:=2.62-float(j)*0.12
			game.box(b,Vector3(x,y,z),Vector3(0.291,0.13,0.327),fabric)
			if (i*7+j*3)%10>5 and j<3:
				game.box(b,Vector3(x,y+0.103,z),Vector3(0.29,0.105,0.325),snow)
		game.box(b,Vector3(x,2.18,0.496),Vector3(0.291,0.20 if i%2==0 else 0.255,0.12),fabric)
	var skin: Material=game.mat(Color("#f4b583"),0.91,0.06)
	var shadow: Material=game.mat(Color("#ba674d"))
	var hair: Material=game.mat(Color("#5a2d1d"))
	var white: Material=game.mat(Color("#fff4db"))
	# Vendor's angular face, overalls, raised chunky goggles and visible silhouette.
	game.box(b,Vector3(-0.44,1.32,-0.29),Vector3(0.56,0.55,0.38),cream)
	game.box(b,Vector3(-0.44,1.33,-0.075),Vector3(0.34,0.45,0.08),wood)
	game.box(b,Vector3(-0.44,1.79,-0.28),Vector3(0.55,0.53,0.48),skin)
	game.box(b,Vector3(-0.44,2.05,-0.29),Vector3(0.58,0.19,0.49),hair)
	game.box(b,Vector3(-0.55,2.16,-0.30),Vector3(0.40,0.11,0.40),hair)
	for side in [-1.0,1.0]:
		var s:float=float(side)
		game.box(b,Vector3(-0.44+s*0.299,1.79,-0.25),Vector3(0.10,0.14,0.16),shadow)
		game.box(b,Vector3(-0.44+s*0.130,1.96,-0.015),Vector3(0.20,0.13,0.085),gold)
		game.box(b,Vector3(-0.44+s*0.130,1.97,0.032),Vector3(0.136,0.076,0.020),cyan)
		game.box(b,Vector3(-0.44+s*0.134,1.78,-0.028),Vector3(0.103,0.13,0.040),white)
		game.box(b,Vector3(-0.423+s*0.134,1.76,-0.002),Vector3(0.059,0.071,0.019),hair)
		game.box(b,Vector3(-0.44+s*0.32,1.18,0.11),Vector3(0.21,0.19,0.31),skin)
	game.box(b,Vector3(-0.44,1.64,-0.016),Vector3(0.147,0.07,0.027),shadow)
	# Hanging blueprint and two physical upgrade cards. Prices reflect existing gameplay.
	game.box(b,Vector3(-1.12,1.76,-0.46),Vector3(0.74,0.56,0.07),plank)
	game.box(b,Vector3(-1.12,1.76,-0.414),Vector3(0.64,0.45,0.023),ink)
	game.box(b,Vector3(-1.12,1.78,-0.394),Vector3(0.38,0.027,0.012),cyan)
	game.box(b,Vector3(-1.19,1.74,-0.394),Vector3(0.027,0.11,0.012),cyan)
	_card(game,b,0.47,cyan,navy,"RAPID",int(prices["rapid"]),false,red,gold)
	_card(game,b,1.31,rose,ink,"MAG",int(prices["extended_mag"]),true,red,gold)
	# Red runner, wooden crates, lanterns and spare workshop hardware.
	game.box(b,Vector3(-0.38,1.114,0.25),Vector3(0.78,0.018,0.54),cream)
	game.box(b,Vector3(-0.38,1.113,0.33),Vector3(0.66,0.027,0.40),bright_red)
	game.box(b,Vector3(-0.38,0.956,0.514),Vector3(0.78,0.27,0.04),cream)
	game.box(b,Vector3(-0.38,0.978,0.54),Vector3(0.67,0.21,0.027),bright_red)
	for x in [-1.34,1.62]:
		game.box(b,Vector3(x,1.34,0.47),Vector3(0.15,0.22,0.18),gold)
		game.box(b,Vector3(x,1.47,0.47),Vector3(0.23,0.06,0.22),dark)
		game.box(b,Vector3(x,1.21,0.47),Vector3(0.22,0.047,0.22),dark)
		game.call_deferred("lamp",b.position+Vector3(x,1.45,0.77),Color("#ffbc68"),1.40,3.25)
	for x in [1.83,-1.83]:
		game.box(b,Vector3(x,0.24,0.12),Vector3(0.53,0.46,0.54),wood)
		game.box(b,Vector3(x,0.24,0.40),Vector3(0.48,0.38,0.036),dark)
		for j in range(4):
			var piece: MeshInstance3D=game.box(b,Vector3(x,0.11+float(j)*0.084,0.424),Vector3(0.44,0.071,0.022),plank)
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var diagonal: MeshInstance3D=game.box(b,Vector3(x,0.235,0.45),Vector3(0.09,0.47,0.036),wood)
		diagonal.rotation.z=0.68
		game.box(b,Vector3(x,0.484,0.11),Vector3(0.49,0.043,0.47),snow)
	# Snow conforms to walkable sidewalk; all decorative meshes have the kiosk as parent.
	for i in range(26):
		var x:=float((i*19)%29-14)*0.175
		var z:=float((i*13)%23-12)*0.137+0.22
		if absf(x)<1.2 and z<0.28:
			continue
		var size:=0.19+float(i%6)*0.065
		game.box(b,Vector3(x,0.018,z),Vector3(size,0.028,size*0.64),snow if i%4 else ice)
	var pine: Material=game.mat(Color("#295a54"),0.84,0.08)
	var pine_dark: Material=game.mat(Color("#25474a"),0.93,0.08)
	for pos in [Vector3(-2.31,0,-0.78),Vector3(2.64,0,-1.20),Vector3(-3.17,0,0.31)]:
		var scale:float=0.67 if pos.x< -3.0 else 1.0
		for j in range(4):
			var d:float=(1.13-float(j)*0.21)*scale
			var y:float=(0.43+float(j)*0.39)*scale
			game.box(b,pos+Vector3(0,y,0),Vector3(d,0.55*scale,d),pine if j%2 else pine_dark)
			game.box(b,pos+Vector3(0,y+0.27*scale,d*0.08),Vector3(d*0.86,0.08,d*0.94),snow)
		game.box(b,pos+Vector3(0,1.90*scale,0),Vector3(0.28,0.23,0.28)*scale,snow)

	# The stall is a winter pocket in the existing night street; icy stone is fitted
	# around the stall without changing collision or the nighttime district.
	var stone: Material=game.mat(Color("#66758f"),0.88,0.11)
	var tall_stone: Material=game.mat(Color("#74859e"),0.84,0.10)
	for zi in range(10):
		for xi in range(14):
			var x:=float(xi-7)*0.345
			var z:=float(zi-3)*0.34
			var tile:Material=snow if (zi*11+xi*7)%19<3 else (stone if (zi+xi)%3==2 else tall_stone)
			game.box(b,Vector3(x,0.005,z),Vector3(0.326,0.018,0.325),tile)
	_batch_box_materials(b)

static func _batch_box_materials(base:Node3D)->void:
	# Many voxel blocks share few materials. Static local batching means one draw
	# per material instead of one draw per product/pixel. Labels remain separate.
	var buckets:Dictionary={}
	for node in base.get_children():
		var mesh_node:=node as MeshInstance3D
		if mesh_node==null or not(mesh_node.mesh is BoxMesh):
			continue
		var key:Material=mesh_node.material_override
		if not buckets.has(key):
			var surface:=SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			buckets[key]=surface
		var dst:SurfaceTool=buckets[key]
		dst.append_from(mesh_node.mesh,0,mesh_node.transform)
		base.remove_child(mesh_node)
		mesh_node.queue_free()
	for key in buckets:
		var dst:SurfaceTool=buckets[key]
		dst.set_material(key)
		var combined:=MeshInstance3D.new()
		combined.mesh=dst.commit()
		base.add_child(combined)


static func _card(game:Node3D,b:Node3D,x:float,glow:Material,bg:Material,kind:String,price:int,heart:bool, red:Material,gold:Material) -> void:
	game.box(b,Vector3(x,1.76,-0.09),Vector3(0.73,0.83,0.080),glow)
	game.box(b,Vector3(x,1.76,-0.035),Vector3(0.64,0.74,0.032),bg)
	game.box(b,Vector3(x,1.35,0),Vector3(0.67,0.044,0.018),gold)
	game.box(b,Vector3(x-0.126,1.56,0),Vector3(0.079,0.095,0.025),gold)
	_label(b,str(price),Vector3(x+0.058,1.56,0.023),0.00375,Color("#fff2cc"),41)
	_label(b,kind,Vector3(x,2.00,0.018),0.0021,Color("#ffffff"),37)
	if heart:
		game.box(b,Vector3(x-0.050,1.82,0.014),Vector3(0.13,0.13,0.028),red)
		game.box(b,Vector3(x+0.070,1.82,0.014),Vector3(0.13,0.13,0.028),red)
		game.box(b,Vector3(x+0.01,1.752,0.014),Vector3(0.14,0.082,0.030),red)
		game.box(b,Vector3(x+0.019,1.693,0.014),Vector3(0.07,0.045,0.030),red)
	else:
		game.box(b,Vector3(x-0.040,1.81,0.014),Vector3(0.28,0.093,0.03),glow)
		game.box(b,Vector3(x+0.141,1.827,0.014),Vector3(0.097,0.073,0.029),gold)
		game.box(b,Vector3(x-0.111,1.743,0.014),Vector3(0.086,0.092,0.029),gold)

static func _label(b:Node3D,txt:String, at:Vector3, pixel:float, tint:Color, font:int) -> void:
	var label:=Label3D.new()
	label.position=at
	label.text=txt
	label.pixel_size=pixel
	label.font_size=font
	label.modulate=tint
	label.outline_size=10
	b.add_child(label)
