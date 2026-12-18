extends RefCounted
## Original voxel filling station: safe exterior loop, no actors or game state.
## Coordinates are D1-world; entrance and onward lane are x ±2.6.
const ASPHALT = preload("res://levels/day_gas_asphalt.gdshader")
const SHOP = preload("res://levels/day_sunline_shop.gd")
const ROAD_MIN:=64.0
const ROAD_MAX:=105.0
const PALETTE := {
	"chalk":"#eee4cd", "line":"#b1a994", "amber":"#dfaf50", "tar":"#393d3b",
	"oil":"#424747", "curb":"#83877e", "base":"#ada599", "wall":"#bdb296",
	"wood":"#654039", "roof":"#654435", "warmroof":"#84533e", "steel":"#737e7b",
	"glass":"#28464e", "glass_high":"#5d929e", "glass_deep":"#1d353d",
	"blue":"#79c1dd", "pale":"#bedbea", "deep":"#3c6786", "red":"#ba3a40",
	"orange":"#eb7235", "white":"#edede2", "rubber":"#353c40", "side":"#a8b1b1",
	"dirt":"#75674d", "leaf1":"#496147","leaf2":"#607d4c","leaf3":"#79934e","leaf4":"#8c9d5b",
	"purple":"#7e5786","aqua":"#579897","poster":"#ddd4a6","screen":"#add4b9","soil":"#514b38",
	"chrome":"#c9cbc3","stripe":"#dac089","paint":"#ded9c9"
}

static func put(dest:Array,key:String,p:Vector3,s:Vector3,angle:=0.0)->void:
	var form:=Basis(Vector3.UP,angle)*Basis.from_scale(s)
	dest.append([Transform3D(form,p),Color(PALETTE[key])])

static func batch(root:Node3D,d:Array,name_text:String,shadow:=true)->void:
	if d.is_empty():
		return
	var mm:=MultiMesh.new()
	mm.mesh=BoxMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.instance_count=d.size()
	for i in range(d.size()):
		mm.set_instance_transform(i,d[i][0])
		mm.set_instance_color(i,d[i][1])
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=0.75
	var n:=MultiMeshInstance3D.new()
	n.name=name_text
	n.multimesh=mm
	n.material_override=material
	if not shadow:
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)

static func label(root:Node3D,name_text:String,p:Vector3,scale_text:float,ink:String,angle:=PI)->void:
	var n:=Label3D.new()
	n.text=name_text
	n.position=p
	n.rotation.y=angle
	n.font_size=48
	n.pixel_size=scale_text
	n.modulate=Color(PALETTE[ink])
	n.outline_size=0
	root.add_child(n)

static func solid(g:Node3D,at:Vector3,dim:Vector3)->void:
	g.map_boxes.append(AABB(at-dim*0.5,dim))

static func ground(root:Node3D)->void:
	var plane:=MeshInstance3D.new()
	plane.name="WornGreyAsphalt"
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(44.8,41.0)
	plane.mesh=mesh
	plane.position=Vector3(0,-0.004,84.5)
	var m:=ShaderMaterial.new()
	m.shader=ASPHALT
	plane.material_override=m
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plane)

static func park_lines(d:Array)->void:
	for i in range(10):
		var x:=4.9+float(i)*1.50
		for j in range(7):
			if (i*3+j*13)%8<5:
				put(d,"line",Vector3(x,0.012,77.2+float(j)*0.66),Vector3(0.08,0.016,0.50))
	for i in range(11):
		if i%4!=1:
			put(d,"stripe",Vector3(0,0.012,67.8+float(i)*3.17),Vector3(0.09,0.014,1.08))
	for z:float in [70.6,100.8]:
		for i in range(7):
			if i!=4:
				put(d,"line",Vector3(-1.9+float(i)*0.63,0.012,z),Vector3(0.29,0.016,0.84))
	for i in range(32):
		var x:=-19.1+float(i*43%380)*0.1
		var z:=67.5+float(i*31%350)*0.1
		put(d,"tar" if i%3==0 else "oil",Vector3(x,0.006,z),Vector3(0.22+float(i%4)*0.12,0.015,0.048),float(i)*0.74)
		if i%4==0:
			put(d,"tar",Vector3(x+0.12,0.006,z+0.1),Vector3(0.36,0.013,0.041),float(i)*0.74+0.71)
	for x:float in [-4.6,-12.0,6.9,12.1]:
		for j in range(5):
			put(d,"oil",Vector3(x+float((j*17)%8)*0.15,0.007,85.3+float(j%4)*0.30),Vector3(0.48-float(j%3)*0.08,0.012,0.36),float(j)*0.62)

static func store(g:Node3D,root:Node3D,b:Array)->void:
	# Keep the same outer envelope, but register real walls rather than
	# the old filled box. The real entry is x9.3–13.3 on the south face.
	var wall_specs:Array[Array]=[
		[Vector3(3.73,1.58,88.0),Vector3(0.26,3.16,12.1)],
		[Vector3(21.27,1.58,88.0),Vector3(0.26,3.16,12.1)],
		[Vector3(12.5,1.58,93.92),Vector3(17.8,3.16,0.26)],
		[Vector3(6.45,1.58,82.08),Vector3(5.70,3.16,0.26)],
		[Vector3(17.35,1.58,82.08),Vector3(8.10,3.16,0.26)],
		[Vector3(11.30,2.89,82.08),Vector3(4.0,0.54,0.26)],
	]
	for pair:Array in wall_specs:
		solid(g,pair[0],pair[1])
	# Front collision corresponds to a full-height wall assembly (opaque
	# sill, glare glazing, jambs, lintel), not an invisible window pass.
	for i in [0,1,2]:
		put(b,"wall",wall_specs[i][0],wall_specs[i][1])
	var roof:Array=[]
	put(b,"base",Vector3(6.45,0.35,81.88),Vector3(5.7,0.64,0.19))
	put(b,"base",Vector3(17.35,0.35,81.88),Vector3(8.1,0.64,0.19))
	put(b,"wall",Vector3(6.45,2.79,82.05),Vector3(5.7,0.64,0.21))
	put(b,"wall",Vector3(17.35,2.79,82.05),Vector3(8.1,0.64,0.21))
	for i in range(4):
		put(roof,"warmroof" if i%2==0 else "roof",Vector3(12.5,3.20+float(i)*0.18,88.0),Vector3(18.5-float(i)*1.05,0.27,13.00-float(i)*1.34))
	put(roof,"wood",Vector3(12.5,3.19,81.42),Vector3(18.56,0.28,0.27))
	put(b,"curb",Vector3(12.5,0.04,80.8),Vector3(17.80,0.08,2.02))
	# Continuous dark commercial glazing with tinted diagonal block reflections.
	for i in range(7):
		if i in [2,3]:
			continue
		var x:=5.26+float(i)*2.40
		put(b,"steel",Vector3(x,2.57,81.87),Vector3(2.18,0.13,0.19))
		put(b,"steel",Vector3(x,0.66,81.87),Vector3(2.18,0.12,0.19))
		put(b,"wall",Vector3(x-1.16,1.59,81.90),Vector3(0.23,1.87,0.25))
		put(b,"wall",Vector3(x+1.16,1.59,81.90),Vector3(0.23,1.87,0.25))
		SHOP.glass(root,Vector3(x,1.59,81.81),Vector3(2.08,1.83,0.04),Color("#4b7785"),0.27)
		put(b,"glass_high",Vector3(x+0.48,2.42,81.67),Vector3(1.02,0.058,0.025))
		put(b,"steel",Vector3(x-0.81,1.60,81.65),Vector3(0.052,1.97,0.035))
		if i not in [2,3]:
			var color:String=["amber","aqua","poster","purple"][i%4]
			put(b,color,Vector3(x-0.38,1.37,81.64),Vector3(0.66,0.77,0.03))
			put(b,"paint",Vector3(x-0.38,1.55,81.60),Vector3(0.50,0.10,0.015))
			put(b,"glass_deep",Vector3(x-0.38,1.19,81.60),Vector3(0.39,0.07,0.015))
	# Open glass double-leaves sit along the side walls, away from the
	# opening. Vertical edge/handles make the open passage read as a door.
	for x:float in [9.28,13.32]:
		SHOP.glass(root,Vector3(x,1.34,82.96),Vector3(0.055,2.44,1.56),Color("#668f9c"),0.24)
		for z:float in [82.20,83.72]:
			put(b,"steel",Vector3(x,1.34,z),Vector3(0.067,2.47,0.064))
		for y:float in [0.13,2.55]:
			put(b,"steel",Vector3(x,y,82.96),Vector3(0.066,0.07,1.54))
		put(b,"chrome",Vector3(x+0.08,1.30,83.46),Vector3(0.14,0.34,0.073))
		solid(g,Vector3(x,1.34,82.96),Vector3(0.16,2.48,1.61))
	put(b,"steel",Vector3(11.30,0.042,81.96),Vector3(4.02,0.048,0.16))
	put(b,"steel",Vector3(20.57,1.52,81.88),Vector3(1.65,1.84,0.19))
	put(b,"deep",Vector3(11.28,2.81,81.56),Vector3(7.14,0.58,0.14))
	label(root,"SUNLINE MARKET",Vector3(11.28,2.79,81.47),0.013,"chalk")
	label(root,"COLD DRINKS",Vector3(17.27,1.78,81.58),0.006,"chalk")
	label(root,"OPEN",Vector3(8.92,1.77,81.56),0.007,"chalk")
	batch(root,roof,"SunlineShopRoof")
	SHOP.install(g,root,root.get_node("SunlineShopRoof"))

static func canopy(g:Node3D,root:Node3D,b:Array)->void:
	put(b,"pale",Vector3(-10.4,4.92,89.2),Vector3(17.4,0.44,12.8))
	put(b,"blue",Vector3(-10.4,5.27,89.2),Vector3(17.6,0.55,13.0))
	for z:float in [82.69,95.71]:
		put(b,"red",Vector3(-10.4,5.07,z),Vector3(17.65,0.14,0.069))
		put(b,"pale",Vector3(-10.4,5.54,z),Vector3(17.65,0.06,0.072))
	for x:float in [-19.21,-1.59]:
		put(b,"red",Vector3(x,5.07,89.2),Vector3(0.070,0.14,13.03))
	for x:float in [-16.1,-4.9]:
		for z:float in [85.5,93.3]:
			put(b,"white",Vector3(x,2.42,z),Vector3(0.63,4.83,0.61))
			put(b,"curb",Vector3(x,0.21,z),Vector3(0.79,0.42,0.80))
			put(b,"deep",Vector3(x,0.51,z),Vector3(0.69,0.11,0.69))
			solid(g,Vector3(x,2.42,z),Vector3(0.68,4.82,0.66))
	for x:float in [-15.1,-10.2,-5.5]:
		for z:float in [84.7,90.1,94.3]:
			put(b,"white",Vector3(x,4.65,z),Vector3(1.55,0.10,0.17))
	put(b,"deep",Vector3(-10.3,5.30,82.62),Vector3(6.01,0.42,0.10))
	label(root,"SUNLINE FUEL",Vector3(-10.3,5.3,82.54),0.012,"chalk")
	solid(g,Vector3(-10.4,4.96,89.2),Vector3(17.44,0.47,12.90))
	for x:float in [-14.05,-7.32]:
		pump(g,root,b,x,87.6,"01" if x<-10.0 else "03")
		pump(g,root,b,x,91.6,"02" if x<-10.0 else "04")

static func pump(g:Node3D,root:Node3D,b:Array,x:float,z:float,num:String)->void:
	put(b,"curb",Vector3(x,0.10,z),Vector3(1.30,0.20,2.02))
	put(b,"stripe",Vector3(x,0.205,z-0.97),Vector3(1.28,0.05,0.075))
	put(b,"deep",Vector3(x,0.80,z),Vector3(0.81,1.20,0.64))
	put(b,"white",Vector3(x,1.60,z),Vector3(0.88,0.62,0.66))
	put(b,"screen",Vector3(x,1.58,z-0.343),Vector3(0.46,0.31,0.046))
	put(b,"red",Vector3(x,1.97,z),Vector3(0.93,0.13,0.68))
	put(b,"rubber",Vector3(x-0.46,0.92,z-0.19),Vector3(0.09,0.77,0.09))
	put(b,"rubber",Vector3(x-0.35,0.54,z-0.19),Vector3(0.28,0.06,0.09))
	put(b,"steel",Vector3(x-0.38,1.27,z-0.24),Vector3(0.19,0.12,0.14))
	for w:float in [-0.56,0.56]:
		put(b,"amber",Vector3(x+w,0.44,z-0.65),Vector3(0.11,0.64,0.11))
	label(root,num,Vector3(x,1.61,z-0.384),0.0042,"tar")
	solid(g,Vector3(x,1.10,z),Vector3(0.96,1.91,0.70))

static func cone(b:Array,x:float,z:float)->void:
	put(b,"rubber",Vector3(x,0.035,z),Vector3(0.44,0.07,0.44))
	put(b,"orange",Vector3(x,0.165,z),Vector3(0.31,0.21,0.31))
	put(b,"white",Vector3(x,0.304,z),Vector3(0.22,0.095,0.22))
	put(b,"orange",Vector3(x,0.411,z),Vector3(0.14,0.13,0.14))
	put(b,"orange",Vector3(x,0.494,z),Vector3(0.076,0.048,0.076))

static func sign_token(root:Node3D,p:Vector3)->void:
	var disc:=MeshInstance3D.new()
	var mesh:=CylinderMesh.new()
	mesh.top_radius=0.39
	mesh.bottom_radius=0.39
	mesh.height=0.10
	mesh.radial_segments=12
	disc.mesh=mesh
	disc.position=p
	disc.rotation.x=PI*0.5
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(PALETTE.red)
	disc.material_override=mat
	root.add_child(disc)
	label(root,"S",p+Vector3(0,0,-0.062),0.0093,"chalk")

static func trucks_and_fence(g:Node3D,b:Array)->void:
	for x:float in [-12.3,-6.1,7.8,15.3]:
		put(b,"base",Vector3(x,0.62,98.25),Vector3(5.60,1.24,0.31))
		put(b,"chalk",Vector3(x,1.28,98.25),Vector3(5.68,0.095,0.38))
		solid(g,Vector3(x,0.63,98.25),Vector3(5.60,1.27,0.33))
		for offset:float in [-2.75,2.75]:
			put(b,"curb",Vector3(x+offset,0.79,98.25),Vector3(0.26,1.55,0.36))
	for x:float in [-13.7,-6.92,9.46,16.56]:
		var z:=100.73+2.0*float(int(absf(x))%2)
		put(b,"white",Vector3(x,1.53,z),Vector3(2.36,2.27,4.40))
		put(b,"white",Vector3(x,1.04,z-2.68),Vector3(2.18,1.48,1.42))
		put(b,"glass",Vector3(x,1.41,z-3.40),Vector3(1.69,0.53,0.056))
		put(b,"glass_deep",Vector3(x,0.59,z-3.42),Vector3(0.81,0.24,0.064))
		put(b,"steel",Vector3(x,0.43,z-3.47),Vector3(2.08,0.14,0.075))
		put(b,"side",Vector3(x,0.41,z),Vector3(2.26,0.18,4.41))
		for i in range(5):
			put(b,"side",Vector3(x-1.192,1.45,z-1.7+0.81*float(i)),Vector3(0.044,2.11,0.031))
		for offset:float in [-0.98,0.98]:
			put(b,"chalk",Vector3(x+offset,0.67,z-3.44),Vector3(0.28,0.21,0.069))
			for wheel:float in [-2.29,1.58]:
				put(b,"rubber",Vector3(x+offset,0.42,z+wheel),Vector3(0.49,0.75,0.85))
				put(b,"steel",Vector3(x+offset*1.24,0.42,z+wheel),Vector3(0.048,0.39,0.41))
		solid(g,Vector3(x,1.25,z-0.53),Vector3(2.41,2.56,5.64))

static func tree(b:Array,x:float,z:float,i:int)->void:
	var h:=4.9+0.36*float(i%4)
	put(b,"soil",Vector3(x,0.036,z),Vector3(1.72,0.04,1.66))
	put(b,"wood",Vector3(x,h*0.35,z),Vector3(0.31,h*0.70,0.33))
	for j in range(9):
		var a:=float(j)*2.39+float(i)*0.58
		var spread:=0.99+float(j%4)*0.24
		var pos:=Vector3(x+cos(a)*spread,h*0.70+0.32*float(j%5),z+sin(a)*spread)
		put(b,"leaf"+str(1+(i+j)%4),pos,Vector3(1.40+0.13*float(j%3),1.18+0.10*float(j%4),1.65),a)
	put(b,"leaf3",Vector3(x,h*0.97,z),Vector3(1.75,1.29,1.85),0.3*float(i))

static func build(g:Node3D)->Node3D:
	var root:=Node3D.new()
	root.name="DayGasStation"
	g.add_child(root)
	ground(root)
	var surface:Array=[]
	var blocks:Array=[]
	park_lines(surface)
	store(g,root,blocks)
	canopy(g,root,blocks)
	# Exactly two white-band orange cones.
	cone(blocks,-3.43,74.2)
	cone(blocks,3.02,77.8)
	put(blocks,"steel",Vector3(-16.6,1.29,74.8),Vector3(0.15,2.57,0.17))
	put(blocks,"steel",Vector3(8.2,1.21,79.20),Vector3(0.15,2.42,0.16))
	sign_token(root,Vector3(-16.6,2.64,74.8))
	sign_token(root,Vector3(8.2,2.49,79.20))
	trucks_and_fence(g,blocks)
	for i in range(15):
		var x:=-21.1+3.12*float(i)
		if absf(x)<3.55:
			continue
		tree(blocks,x,104.0+0.52*float(i%3),i)
	for i in range(5):
		tree(blocks,-20.9,74.7+5.12*float(i),16+i)
	for x:float in [-19.28,19.17]:
		for j in range(4):
			put(blocks,"curb",Vector3(x,0.08,66.7+2.14*float(j)),Vector3(0.18,0.16,1.82))
	batch(root,surface,"CracksOilWornPaint",false)
	batch(root,blocks,"BatchedGasStationArchitecture")
	return root
