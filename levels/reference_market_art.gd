extends RefCounted

const NightPalette = preload("res://art/materials/night_palette.gd")

const FLOOR=preload("res://lighting/reference_market_floor.gdshader")
const CEILING=preload("res://lighting/reference_market_ceiling.gdshader")

static func put(b:Dictionary,key:String,p:Vector3,s:Vector3)->void:
	if not b.has(key):
		b[key]=[]
	b[key].append(Transform3D(Basis.from_scale(s),p))

static func batch(root:Node3D,b:Dictionary,catalog:Dictionary)->void:
	var unit:=BoxMesh.new()
	for key in b:
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=unit
		multi.instance_count=b[key].size()
		for i in range(multi.instance_count):
			multi.set_instance_transform(i,b[key][i])
		var instance:=MultiMeshInstance3D.new()
		instance.name="VM_"+key
		instance.multimesh=multi
		instance.material_override=catalog[key]
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)

# Mounted signs and package details are cosmetic only. Keep paints batched,
# preserve the reference capture's clear line through the fighting lane.
static func add_store_sign(root:Node3D, words:String, where:Vector3, color:Color, px:float)->void:
	var label:=Label3D.new()
	label.text=words
	label.position=where
	label.modulate=color
	label.outline_size=0
	label.font_size=40
	label.pixel_size=px
	label.shaded=false
	label.no_depth_test=false
	root.add_child(label)

static func pack_front(b:Dictionary,x:float,y:float,z:float,h:float,key:String,kind:int,print_faces:bool=false)->void:
	if print_faces:
		# The three large, original marks read from the aisle without text:
		# cereal carton with offset corner tab, foil bag with diamond seal,
		# canned food with a horizontal stripe around the body.
		match kind:
			0:
				put(b,key,Vector3(x,y+0.044+h*0.5,z),Vector3(0.23,h,0.226))
				put(b,"white",Vector3(x,y+0.049+h,z),Vector3(0.22,0.037,0.192))
				put(b,"label",Vector3(x-0.119,y+0.048+h*0.57,z),Vector3(0.020,h*0.48,0.162))
				put(b,key,Vector3(x-0.132,y+0.048+h*0.69,z+0.046),Vector3(0.014,h*0.16,0.051))
			1:
				put(b,key,Vector3(x,y+0.073+h*0.47,z),Vector3(0.18,h*0.89,0.219))
				put(b,key,Vector3(x,y+0.063+h,z),Vector3(0.11,0.040,0.213))
				put(b,"label",Vector3(x-0.096,y+h*0.56+0.074,z),Vector3(0.018,0.107,0.107))
				var patches:Array=b["label"]
				var patch:Transform3D=patches.back()
				patch.basis=patch.basis.rotated(Vector3.RIGHT,PI*0.25)
				patches[-1]=patch
				put(b,"gold",Vector3(x-0.109,y+h*0.56+0.074,z),Vector3(0.012,0.043,0.060))
			_:
				put(b,key,Vector3(x,y+0.052+h*0.39,z),Vector3(0.192,h*0.78,0.181))
				put(b,"endcap",Vector3(x,y+0.064+h*0.78,z),Vector3(0.196,0.030,0.184))
				put(b,"label",Vector3(x,y+0.05+h*0.38,z),Vector3(0.197,h*0.21,0.186))
				put(b,"frame",Vector3(x-0.105,y+0.05+h*0.38,z),Vector3(0.014,h*0.073,0.145))
		return
	match kind:
		0:
			# Carton with contrasting top seam and bold centered product mark.
			put(b,key,Vector3(x,y+0.044+h*0.5,z),Vector3(0.23,h,0.226))
			put(b,"white",Vector3(x,y+0.049+h,z),Vector3(0.22,0.037,0.192))
			put(b,"label",Vector3(x-0.128,y+0.048+h*0.56,z),Vector3(0.024,h*0.27,0.185))
			put(b,key,Vector3(x-0.143,y+0.048+h*0.56,z),Vector3(0.018,h*0.19,0.056))
		1:
			# Stepped foil bag with sealed shoulders and small printed patch.
			put(b,key,Vector3(x,y+0.073+h*0.47,z),Vector3(0.18,h*0.89,0.219))
			put(b,key,Vector3(x,y+0.063+h,z),Vector3(0.16,0.040,0.168))
			put(b,"label",Vector3(x-0.099,y+h*0.56+0.074,z),Vector3(0.028,h*0.31,0.124))
			put(b,"gold",Vector3(x-0.116,y+h*0.56+0.074,z),Vector3(0.024,h*0.12,0.072))
		_:
			# Squared voxel tin with metal lid and high-contrast band.
			put(b,key,Vector3(x,y+0.052+h*0.39,z),Vector3(0.192,h*0.78,0.181))
			put(b,"endcap",Vector3(x,y+0.064+h*0.78,z),Vector3(0.196,0.030,0.184))
			put(b,"label",Vector3(x-0.103,y+0.05+h*0.36,z),Vector3(0.022,h*0.25,0.157))
			put(b,"frame",Vector3(x-0.115,y+0.05+h*0.36,z),Vector3(0.019,h*0.10,0.054))

static func plant(b:Dictionary,x:float,y:float,z:float)->void:
	put(b,"rust",Vector3(x,y+0.16,z),Vector3(0.28,0.32,0.28))
	put(b,"blush",Vector3(x,y+0.29,z),Vector3(0.35,0.095,0.34))
	put(b,"wood",Vector3(x,y+0.342,z),Vector3(0.27,0.024,0.26))
	put(b,"green",Vector3(x,y+0.46,z),Vector3(0.06,0.27,0.07))
	for off in [Vector3(-0.12,0.49,0.05),Vector3(0.12,0.57,-0.05),Vector3(0.0,0.67,0.02),Vector3(0.09,0.48,0.09),Vector3(-0.05,0.53,-0.08)]:
		put(b,"green" if off.y<0.55 else "litgreen",Vector3(x,y,z)+off,Vector3(0.16,0.15,0.14))

static func living_store(root:Node3D,b:Dictionary,paneled_base:bool=false)->void:
	# Contrast: teal chilled aisle, amber checkout signage, gray kickplates.
	for realm in [Vector3(-5.12,2.75,1.04), Vector3(4.89,2.57,1.1)]:
		put(b,"frame",realm,Vector3(0.19,0.23,2.72))
		put(b,"edge",realm+Vector3(0,0.01,0),Vector3(0.210,0.044,2.64))
	put(b,"chill",Vector3(-5.005,2.75,1.04),Vector3(0.026,0.17,2.66))
	put(b,"rust",Vector3(4.775,2.57,1.1),Vector3(0.026,0.17,2.66))

	# Back-wall checkout marquee and mounted stationery, all off the route.
	put(b,"wood",Vector3(4.42,3.045,-8.65),Vector3(3.82,0.75,0.15))
	put(b,"blush",Vector3(4.42,3.055,-8.55),Vector3(3.64,0.59,0.10))
	put(b,"counter",Vector3(4.42,2.75,-8.53),Vector3(3.66,0.08,0.14))
	put(b,"lamp",Vector3(4.42,3.32,-8.52),Vector3(3.52,0.045,0.12))
	add_store_sign(root,"CHECKOUT",Vector3(4.42,3.06,-8.485),Color("#fff0d6"),0.0110)
	put(b,"frame",Vector3(5.88,1.87,-8.71),Vector3(0.72,1.01,0.12))
	put(b,"cream",Vector3(5.88,1.87,-8.62),Vector3(0.62,0.92,0.075))
	put(b,"red",Vector3(5.88,2.13,-8.567),Vector3(0.54,0.29,0.028))
	add_store_sign(root,"DAILY",Vector3(5.88,2.13,-8.545),Color("#fff0d6"),0.0043)
	for j in range(3):
		put(b,"rust",Vector3(5.89,1.91-0.119*float(j),-8.565),Vector3(0.32+0.05*float(j%2),0.035,0.028))

	# Product display on the countertop, plant, receipt strip and register trim.
	plant(b,1.43,1.278,-7.45)
	put(b,"frame",Vector3(2.11,1.352,-7.41),Vector3(0.65,0.13,0.45))
	for i in range(4):
		var x:=1.89+0.146*float(i)
		put(b,"red" if i%2==0 else "green",Vector3(x,1.472,-7.39),Vector3(0.115,0.21,0.137))
		put(b,"white",Vector3(x,1.52,-7.306),Vector3(0.074,0.054,0.03))
	put(b,"edge",Vector3(3.78,1.33,-7.16),Vector3(0.34,0.042,0.14))
	put(b,"label",Vector3(4.17,1.292,-7.39),Vector3(0.14,0.022,0.29))
	put(b,"label",Vector3(4.17,1.322,-7.254),Vector3(0.14,0.070,0.028))
	for i in range(3):
		put(b,"dark",Vector3(4.17,1.301,-7.46+0.051*float(i)),Vector3(0.074,0.006,0.018))

	# Existing window opening keeps its full dusk view; thin sill and small
	# planter silhouettes help establish depth without competing with zombies.
	put(b,"edge",Vector3(-2.08,0.76,-8.70),Vector3(8.9,0.088,0.155))
	put(b,"frame",Vector3(-6.44,0.19,-8.78),Vector3(0.84,0.38,0.18))
	if paneled_base:
		# Four pressed panels, with recessed seams against a dark backer and
		# a folded steel lip. All faces fit the original kickplate envelope.
		put(b,"frame",Vector3(-2.26,0.21,-8.83),Vector3(6.96,0.42,0.05))
		for i in range(4):
			put(b,"edge",Vector3(-4.87+i*1.74,0.203,-8.758),Vector3(1.714,0.342,0.094))
		put(b,"edge",Vector3(-2.26,0.399,-8.755),Vector3(6.96,0.042,0.10))
	else:
		put(b,"frame",Vector3(-2.26,0.21,-8.78),Vector3(6.96,0.42,0.15))
	put(b,"wood",Vector3(-4.14,0.819,-8.60),Vector3(0.78,0.13,0.18))
	for i in range(5):
		put(b,"green",Vector3(-4.44+0.14*float(i),0.96+0.028*float(i%3),-8.58),Vector3(0.18,0.16+0.06*float(i%3),0.13))

static func apply(g:Node3D)->void:
	var root:=Node3D.new()
	root.name="ReferenceMarketArt"
	g.add_child(root)
	var b:Dictionary={}
	var mats:Dictionary={}
	var paint:Dictionary={
		"frame":["#273643",0.0],"endcap":["#a0a9cb",0.0],"endcap_face":["#3b4562",0.0],"edge":["#667985",0.0],"dark":["#12243c",0.05],"cyan":["#57efff",1.3],"cooler_kick_led":["#42d7f3",1.1],"chill":["#196c88",0.25],"white":["#e6e0cf",0.0],
		"gold":["#e5a735",0.0],"red":["#b84836",0.0],"green":["#6c9f42",0.0],"blue":["#2b84bd",0.0],"plum":["#b55e93",0.0],"label":["#f3e0bb",0.0],
		"wood":["#7b4034",0.0],"blush":["#cd653e",0.0],"counter":["#c29c75",0.0],"lamp":["#ffc178",0.64],"sky":["#233464",0.42],
		"city1":["#1c2447",0.15],"city2":["#292f52",0.18],"window":["#e9ab58",0.62],"window2":["#597ac9",0.30],"lead":["#28324a",0.05],"litgreen":["#80eca8",0.48],"cream":["#b99a86",0.0],"rust":["#904735",0.0]}
	for key in paint:
		mats[key]=g.mat(Color(paint[key][0]),0.70,float(paint[key][1]))
	# Use the R04 paper/metal grade on the existing v930 fixture batches.
	# Preserve actual bulbs, glass trim, colored items and every transform.
	if g.district == 1 and g.wave_mode and not g.night_district:
		var hardware := NightPalette.PAINTED_HARDWARE
		var paper := NightPalette.PRINTED_PAPER
		mats["frame"] = g.mat(Color(paint.frame[0]).lerp(NightPalette.PAINTED_STEEL, 0.30), hardware.y, 0.0, hardware.x)
		mats["edge"] = g.mat(Color(paint.edge[0]).lerp(NightPalette.COLD_HIGHLIGHT, 0.24), hardware.y, 0.0, hardware.x)
		mats["endcap"] = g.mat(Color(paint.endcap[0]).lerp(NightPalette.REFLECTION_HIGH, 0.24), hardware.y, 0.0, hardware.x)
		mats["label"] = g.mat(Color(paint.label[0]).lerp(NightPalette.PAPER_CREAM, 0.28), paper.y, 0.0, paper.x)
		mats["white"] = g.mat(Color(paint.white[0]).lerp(NightPalette.PAPER_CREAM, 0.16), paper.y, 0.0, paper.x)
	var ceil_surface:=ShaderMaterial.new()
	ceil_surface.shader=CEILING
	for child in g.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			var p:Vector3=child.position
			var s:Vector3=child.mesh.size
			var floor_tile:bool=absf(p.y+0.05)<0.005 and absf(p.x)<7.0 and absf(p.z)<9.0 and absf(s.y-0.10)<0.005
			var floor_fake:bool=p.y>0.002 and p.y<0.005 and p.x>-5.0 and p.x<-3.0 and s.y<0.010
			if absf(p.y-3.82)<0.003 and absf(s.x-14.5)<0.002 and absf(s.z-18.2)<0.002:
				child.material_override=ceil_surface
			var old_lamp:bool=absf(p.y-3.51)<0.003 and absf(p.x-2.30)<0.004
			var old_cooler_stock:bool=absf(p.x+5.15)<0.002 and s.y>=0.24 and s.y<=0.26
			var old_right_stock:bool=absf(p.x-4.91)<0.005 and p.y>0.40 and p.y<2.2
			if floor_tile or floor_fake or old_lamp or old_cooler_stock or old_right_stock:
				child.hide()
	var floor_surface:=ShaderMaterial.new()
	floor_surface.shader=FLOOR
	if g.district == 1 and g.wave_mode and not g.night_district:
		floor_surface.set_shader_parameter("market_worn_finish", true)
	g.box(root,Vector3(0.0,-0.022,0.0),Vector3(14.0,0.044,18.0),floor_surface)
	for z in [-7.22,-3.6,0.02,3.64,7.26]:
		g.overhead_panels.append(g.box(root,Vector3(0.0,3.63,float(z)),Vector3(14.0,0.21,0.10),mats.cream))
		g.overhead_panels.append(g.box(root,Vector3(0.0,3.53,float(z)),Vector3(14.0,0.055,0.16),mats.rust))
	g.lamp(Vector3(3.05,2.50,-6.16),Color("#ffb16c"),3.4,7.1)
	g.lamp(Vector3(-2.70,2.50,-6.75),Color("#f1ba8a"),1.26,6.0)
	g.lamp(Vector3(-1.55,3.1,4.55),Color("#ffe0c8"),2.1,6.3)
	var goods:=["red","gold","blue","plum","green"]
	for bay in range(6):
		var z:=5.2-float(bay)*1.95
		put(b,"frame",Vector3(-5.12,0.32,z),Vector3(0.13,0.28,1.83))
		put(b,"frame",Vector3(-5.12,2.49,z),Vector3(0.13,0.19,1.83))
		# Recessed cyan strip integrated into the cooler kickplate. The
		# existing frame batch serves as trim; LED is one shadowless batch.
		put(b,"frame",Vector3(-5.012,0.207,z),Vector3(0.080,0.128,1.75))
		put(b,"cooler_kick_led",Vector3(-4.966,0.222,z),Vector3(0.020,0.058,1.59))

		for side in [-1,1]:
			put(b,"edge",Vector3(-5.13,1.40,z+float(side)*0.82),Vector3(0.14,1.95,0.12))
			put(b,"cyan",Vector3(-5.04,1.41,z+float(side)*0.72),Vector3(0.023,1.84,0.037))
		put(b,"cyan",Vector3(-5.025,2.33,z),Vector3(0.020,0.043,1.47))
		if g.district == 1 and g.wave_mode and not g.night_district:
			# Rubber meeting stile, two steel standoffs and a raised aisle-facing grip.
			put(b,"frame",Vector3(-5.035,1.40,z+0.64),Vector3(0.040,1.86,0.032))
			for handle_y in [1.22,1.62]:
				put(b,"edge",Vector3(-4.998,handle_y,z+0.56),Vector3(0.100,0.042,0.050))
			put(b,"edge",Vector3(-4.955,1.42,z+0.56),Vector3(0.035,0.44,0.055))
		else:
			put(b,"edge",Vector3(-5.01,1.42,z+0.56),Vector3(0.105,0.36,0.041))
		for r in range(4):
			var y:=0.61+float(r)*0.445
			put(b,"chill",Vector3(-5.06,y,z),Vector3(0.22,0.052,1.47))
			for k in range(7):
				var tz:=z-0.59+float(k)*0.195
				var h:=0.17+float((k+r+bay)%3)*0.047
				var key:String=goods[(r+bay+int(k/2))%goods.size()]
				put(b,key,Vector3(-5.08,y+0.024+h*0.5,tz),Vector3(0.19,h,0.156))
				put(b,"label",Vector3(-4.98,y+h*0.62,tz),Vector3(0.025,h*0.27,0.137))
				if (r+k)%2==0:
					put(b,"white",Vector3(-5.075,y+0.043+h,tz),Vector3(0.100,0.038,0.080))
	for rack in range(4):
		var z:=4.8-float(rack)*3.7
		for side in [-1,1]:
			put(b,"edge",Vector3(4.62,1.15,z+float(side)*1.66),Vector3(0.13,2.31,0.100))
		for r in range(4):
			var y:=0.25+float(r)*0.54
			put(b,"edge",Vector3(4.60,y,z),Vector3(0.10,0.075,3.36))
			for k in range(12):
				var tz:=z-1.46+float(k)*0.265
				var h:=0.25+0.055*float((k+2*r)%3)
				var group:=int(k/3)
				var key:String=goods[(rack+group+r*2)%goods.size()]
				pack_front(b,4.681,y,tz,h,key,(r+rack+group)%3,g.district==1 and g.wave_mode and not g.night_district)
			# Price clips delineate groups without oversized floating text.
			for ticket in range(4):
				put(b,"dark",Vector3(4.533,y+0.006,z-1.19+0.795*float(ticket)),Vector3(0.032,0.081,0.205))
				put(b,"gold",Vector3(4.515,y+0.01,z-1.196+0.795*float(ticket)),Vector3(0.018,0.051,0.151))
	# Front-facing product endcaps give the foreground a strong right frame.
	# Every part stays within the existing display's visual bounds; no new map boxes.
	for rack in [1,2,3]:
		var front:=4.8-float(rack)*3.7+1.68
		put(b,"endcap_face",Vector3(5.115,1.10,front-0.26),Vector3(0.92,2.20,0.09))
		# The near side shares that same tall lip and toe-kick, so the aisle
		# reads as a framed corridor rather than products floating on the wall.
		put(b,"endcap",Vector3(4.665,2.27,front-0.77),Vector3(0.12,0.16,1.48))
		put(b,"frame",Vector3(4.665,0.11,front-0.77),Vector3(0.12,0.22,1.48))
		put(b,"endcap",Vector3(4.665,1.19,front-1.48),Vector3(0.12,2.29,0.16))
		for tier in range(4):
			put(b,"endcap",Vector3(4.667,0.244+float(tier)*0.534,front-0.77),Vector3(0.13,0.092,1.47))

		for x in [4.68,5.55]:
			put(b,"endcap",Vector3(float(x),1.19,front-0.075),Vector3(0.11,2.34,0.145))
		put(b,"endcap",Vector3(5.115,2.31,front-0.11),Vector3(0.98,0.12,0.218))
		put(b,"frame",Vector3(5.115,0.08,front-0.09),Vector3(0.97,0.16,0.18))
		for tier in range(4):
			var ye:=0.23+float(tier)*0.53
			put(b,"endcap",Vector3(5.115,ye,front-0.12),Vector3(0.88,0.09,0.24))
			for col in range(3):
				var xe:=4.84+float(col)*0.265
				var hue:String=["blue","red","plum","gold"][(tier+int(rack)+col/2)%4]
				var he:=0.26+float((tier+col)%3)*0.048
				put(b,hue,Vector3(xe,ye+0.049+he*0.5,front-0.105),Vector3(0.215,he,0.183))
				put(b,"label",Vector3(xe,ye+0.046+he*0.64,front-0.009),Vector3(0.134,0.085,0.014))
				put(b,"white",Vector3(xe,ye+0.062+he,front-0.105),Vector3(0.132,0.026,0.098))
	# Dusk windows are dimensional inlays inside the retained solid rear wall.
	put(b,"sky",Vector3(-2.06,2.19,-8.87),Vector3(8.68,2.79,0.038))
	for i in range(12):
		var x:=-6.15+0.71*float(i)
		var h:=0.65+float((i*37)%11)*0.13
		put(b,"city1" if i%2==0 else "city2",Vector3(x,0.83+h*0.5,-8.835),Vector3(0.57,h,0.022))
		for k in range(5):
			var y:=0.99+0.28*float(k)
			if y>0.81+h:
				break
			for side in [-1,1]:
				if (i+2*k+side)%4!=1:
					put(b,"window" if (i+k+side)%3==0 else "window2",Vector3(x+0.13*float(side),y,-8.81),Vector3(0.10,0.115,0.023))
	for x in [-6.46,-4.35,-2.15,0.05,2.36]:
		put(b,"lead",Vector3(float(x),2.19,-8.75),Vector3(0.12,2.84,0.10))
	for y in [0.8,1.73,2.65,3.58]:
		put(b,"lead",Vector3(-2.05,float(y),-8.75),Vector3(8.95,0.11,0.10))
	# Front-facing register, wrap counter fascia and three warm square pendants.
	put(b,"wood",Vector3(3.0,0.61,-6.88),Vector3(3.55,0.98,0.063))
	put(b,"blush",Vector3(3.0,0.76,-6.835),Vector3(3.52,0.28,0.065))
	put(b,"counter",Vector3(3.0,1.15,-6.83),Vector3(3.70,0.10,0.105))
	put(b,"frame",Vector3(3.77,1.33,-7.35),Vector3(0.42,0.13,0.32))
	put(b,"frame",Vector3(3.77,1.53,-7.39),Vector3(0.28,0.31,0.12))
	put(b,"litgreen",Vector3(3.77,1.55,-7.318),Vector3(0.22,0.16,0.029))
	# A visibly stocked short wall display behind the cash register.
	put(b,"wood",Vector3(3.99,1.68,-8.70),Vector3(1.67,1.35,0.15))
	put(b,"counter",Vector3(3.99,2.31,-8.56),Vector3(1.79,0.12,0.24))
	for row in range(3):
		var y:=1.17+float(row)*0.37
		put(b,"blush",Vector3(3.99,y,-8.52),Vector3(1.75,0.08,0.31))
		for j in range(7):
			var x:=3.25+float(j)*0.24
			put(b,goods[(row+j)%goods.size()],Vector3(x,y+0.14,-8.49),Vector3(0.18,0.23,0.16))
			put(b,"label",Vector3(x,y+0.14,-8.39),Vector3(0.144,0.068,0.054))
	for i in range(3):
		var x:=1.20+float(i)*1.18
		put(b,"frame",Vector3(x,3.48,-5.88),Vector3(0.056,0.65,0.056))
		put(b,"wood",Vector3(x,3.16,-5.88),Vector3(0.40,0.10,0.40))
		put(b,"lamp",Vector3(x,3.01,-5.88),Vector3(0.32,0.23,0.33))
	living_store(root,b,g.district == 1 and g.wave_mode and not g.night_district)
	shop_wear(root,b)
	front_bins(b)
	batch(root,b,mats)

static func shop_wear(root:Node3D,b:Dictionary)->void:
	# Fixture-mounted only: lock plates, shelf labels, checkout notices; no aisle obstruction.
	for i in range(6):
		var z:=5.2-i*1.95
		for j in range(4):
			var y:=0.61+j*0.445
			for k in range(4):
				put(b,"label",Vector3(-4.931,y+0.01,z-0.49+k*0.32),Vector3(0.009,0.043,0.115))
		put(b,"white",Vector3(-4.959,2.083,z-0.63),Vector3(0.011,0.063,0.14))
		put(b,"edge",Vector3(-4.965,1.16,z+0.56),Vector3(0.028,0.48,0.059))
	for row in range(5):
		for col in range(8):
			var stagger:float=(row%2)*0.18
			put(b,"cream",Vector3(1.38+float(col)*0.43+stagger,0.29+row*0.11,-6.835),Vector3(0.414,0.094,0.016))
	put(b,"frame",Vector3(3.02,0.78,-6.804),Vector3(1.36,0.26,0.025))
	add_store_sign(root,"THANK YOU",Vector3(3.02,0.78,-6.788),Color("#ffe3a8"),0.0045)
	put(b,"wood",Vector3(5.91,1.73,-8.81),Vector3(1.05,1.31,0.055))
	put(b,"label",Vector3(5.91,1.73,-8.77),Vector3(0.94,1.19,0.029))
	put(b,"plum",Vector3(5.91,2.11,-8.747),Vector3(0.91,0.23,0.02))
	add_store_sign(root,"LOCAL",Vector3(5.91,2.11,-8.73),Color("#fff4d1"),0.0035)
	for j in range(5):
		put(b,"edge",Vector3(5.91,1.83-j*0.10,-8.745),Vector3(0.74-(j%3)*0.08,0.022,0.012))

static func front_bins(b:Dictionary)->void:
	# Different goods at two tiers within the existing first rack.
	for row in range(2):
		var y:=0.25+row*0.54
		for i in range(3):
			var z:=3.89+i*0.58
			put(b,"wood" if row==0 else "frame",Vector3(4.56,y+0.12,z),Vector3(0.10,0.16,0.54))
			put(b,"label",Vector3(4.50,y+0.115,z),Vector3(0.022,0.075,0.22))
			for j in range(3):
				put(b,"gold" if row==0 else "green",Vector3(4.62,y+0.24,z-0.16+j*0.16),Vector3(0.11,0.12,0.11))
