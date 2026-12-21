extends RefCounted
## Original heavy's battered survey vest. Coordinates are local to the torso mount.
static var cached:ArrayMesh
const N := 16
const R := [[.622,.23,.15],[.69,.272,.17],[.81,.296,.188],[.88,.31,.195],[1.02,.322,.202],[1.095,.356,.19],[1.145,.351,.164],[1.181,.153,.114]]

static func point(j:int,i:int)->Vector3:
	var a := TAU*float(i%N)/N
	var r:Array=R[j]
	var y:=float(r[0])
	if j==0: y-=.022*absf(sin(3*a))
	if j>=4: y+=maxf(0,-sin(a))*.022
	return Vector3(sin(a)*float(r[1]),y,cos(a)*float(r[2])-.004)

static func build()->ArrayMesh:
	if cached!=null: return cached
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in R.size()-1:
		for i in N:
			var c:=Color("#a95631")
			if i in [0,15] or j==0: c=Color("#46413e")
			elif j==2 or (j>=3 and i in [1,6,9,14]): c=Color("#d5be89")
			elif j==6: c=Color("#714330")
			elif i in [2,13] and j==1: c=Color("#69483d")
			tri(s,point(j,i),point(j+1,i),point(j,i+1),c)
			tri(s,point(j,i+1),point(j+1,i),point(j+1,i+1),c)
	for i in N:
		tri(s,point(0,i),point(0,i+1),Vector3(0,.616,-.004),Color("#514139"))
		tri(s,point(7,i+1),point(7,i),Vector3(0,1.18,-.004),Color("#69544a"))
	s.generate_normals()
	s.index()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.94
	s.set_material(m)
	cached=s.commit()
	return cached

static func tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	for p:Vector3 in [a,b,c]:
		s.set_color(tint)
		s.add_vertex(p)
