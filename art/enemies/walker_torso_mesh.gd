extends RefCounted
## Original joint-local work shirt, shaped from hem to collar.
static var cached: ArrayMesh
const N := 24
const R := [
	[.65,.223,.147],[.69,.231,.152],[.80,.225,.151],
	[.90,.249,.171],[1.01,.272,.178],[1.10,.307,.162],
	[1.145,.30,.149],[1.18,.166,.115],[1.205,.119,.106]
]

static func point(j:int,i:int)->Vector3:
	var t:=TAU*(i%N)/float(N)
	var p:Array=R[j]
	var fold:=1.0+.031*cos(4*t+j*.32)+.018*sin(7*t)
	var y:=float(p[0])
	if j==0:
		y-=.035*absf(sin(3*t+.5))+.012*sin(7*t)
	return Vector3(sin(t)*float(p[1])*fold,y,cos(t)*float(p[2])*fold-.009)

static func build()->ArrayMesh:
	if cached!=null: return cached
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in R.size()-1:
		for i in N:
			var c:=Color("#c8bea1")
			if j==7: c=Color("#8e846c")
			elif (i==0 or i==N-1) and j>=2 and j<=5: c=Color("#87524c")
			elif (i==3 and j in [0,1]) or (i==4 and j==0): c=Color("#81905e")
			elif j==0: c=Color("#b5a78d")
			tri(s,point(j,i),point(j+1,i),point(j,i+1),c)
			tri(s,point(j,i+1),point(j+1,i),point(j+1,i+1),c)
	for i in N:
		tri(s,point(0,i),point(0,i+1),Vector3(0,.637,-.009),Color("#aa9c83"))
		tri(s,point(8,i+1),point(8,i),Vector3(0,1.205,-.009),Color("#879362"))
	s.generate_normals()
	s.index()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.92
	s.set_material(m)
	cached=s.commit()
	return cached

static func tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	for p:Vector3 in [a,b,c]:
		s.set_color(color)
		s.add_vertex(p)
