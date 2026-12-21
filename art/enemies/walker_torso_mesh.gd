extends RefCounted
## Original joint-local work shirt, shaped from hem to collar.
static var cache:Dictionary={}
const N := 24
const R := [
	[.65,.223,.147],[.69,.231,.152],[.80,.225,.151],
	[.90,.249,.171],[1.01,.272,.178],[1.10,.307,.162],
	[1.145,.30,.149],[1.18,.166,.115],[1.205,.119,.106]
]

static func point(j:int,i:int,r11:bool)->Vector3:
	var t:=TAU*(i%N)/float(N)
	var p:Array=R[j]
	var fold:=1.0+.031*cos(4*t+j*.32)+.018*sin(7*t)
	var y:=float(p[0])
	if j==0:
		y-=.035*absf(sin(3*t+.5))+.012*sin(7*t)
		# Pull one side of the lower seam upward as if caught and torn.
		if r11 and i%N==5: y+=.035
		elif r11 and i%N==6: y+=.017
	return Vector3(sin(t)*float(p[1])*fold,y,cos(t)*float(p[2])*fold-.009)

# 0 civilian, 1 clerk, 2 violet knit, 3 denim, 4 workwear.
static func build(r11:bool=false,variant:int=0)->ArrayMesh:
	var key := clampi(variant,0,4) if r11 else -1
	if cache.has(key): return cache[key]
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in R.size()-1:
		for i in N:
			var c:=Color("#c8bea1")
			if j==7: c=Color("#8e846c")
			elif (i==0 or i==N-1) and j>=2 and j<=5: c=Color("#87524c")
			elif (i==3 and j in [0,1]) or (i==4 and j==0): c=Color("#81905e")
			elif j==0: c=Color("#b5a78d")
			# A faded patch pocket with a darker flap on the forward chest.
			elif r11 and i in [2,3,4] and j==5: c=Color("#938b70")
			elif r11 and i in [2,3,4] and j==4: c=Color("#afa88c")
			elif r11 and i in [8,9,10,11,12,13,14,15] and j==6: c=Color("#bab096")
			elif r11 and i==5 and j in [1,2]: c=Color("#a69a80")
			if key>0: c=clothing(key,j,i)
			tri(s,point(j,i,r11),point(j+1,i,r11),point(j,i+1,r11),c)
			tri(s,point(j,i+1,r11),point(j+1,i,r11),point(j+1,i+1,r11),c)
	for i in N:
		tri(s,point(0,i,r11),point(0,i+1,r11),Vector3(0,.637,-.009),Color("#aa9c83"))
		tri(s,point(8,i+1,r11),point(8,i,r11),Vector3(0,1.205,-.009),Color("#879362"))
	s.generate_normals()
	s.index()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.92
	s.set_material(m)
	cache[key]=s.commit()
	return cache[key]

static func clothing(variant:int,j:int,i:int)->Color:
	var placket := i==0 or i==N-1
	var pocket := i in [2,3,4] and j in [4,5]
	match variant:
		1:
			if j>=6 or placket: return Color("#59232c")
			if i in [2,3] and j==5: return Color("#d4c3a0")
			return Color("#a94b45") if j>0 else Color("#713432")
		2:
			if j>=6 or j==0: return Color("#432c52")
			if j==2 or j==4: return Color("#815e91")
			return Color("#6b467c")
		3:
			if placket: return Color("#b09b78")
			if j>=6 or pocket: return Color("#63849b")
			return Color("#45647f") if j>0 else Color("#314963")
		4:
			if j==3 or j==5: return Color("#c0ab78")
			if j>=6 or placket: return Color("#6c4d36")
			return Color("#a87743") if j>0 else Color("#81603d")
	return Color("#c8bea1")

static func tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	for p:Vector3 in [a,b,c]:
		s.set_color(color)
		s.add_vertex(p)
