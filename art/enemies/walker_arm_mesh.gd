extends RefCounted
## Original joint-local sculpture. Alternating cloth and skin meet at a ragged cuff.
static var cache: Dictionary = {}
const SIDES := 14
# Cross-sections from shoulder to finger tips: y, x radius, depth radius, forward offset.
const PROFILE := [
	[.038,.049,.061,.0], [.018,.097,.105,.0], [-.050,.116,.122,.0],
	[-.112,.107,.116,.003], [-.164,.095,.103,.003], [-.179,.079,.083,.003],
	[-.223,.078,.085,-.008], [-.266,.085,.091,-.005], [-.346,.074,.078,.006],
	[-.392,.055,.059,.015], [-.428,.072,.072,.024], [-.474,.085,.077,.032],
	[-.518,.071,.062,.037], [-.538,.043,.044,.036]
]

static func build(side:String) -> ArrayMesh:
	if cache.has(side):
		return cache[side]
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in PROFILE.size()-1:
		for i in SIDES:
			var a:=point(j,i,side)
			var b:=point(j,i+1,side)
			var c:=point(j+1,i,side)
			var d:=point(j+1,i+1,side)
			var color:=Color("#c8bea1") if j<4 else Color("#a79980") if j==4 else Color("#84915d")
			if j>=11 and (i+1)%3==0:
				color=Color("#758051")
			add(s,a,b,c,color)
			add(s,b,d,c,color)
	for i in SIDES:
		add(s,point(0,i+1,side),point(0,i,side),Vector3(0,.043,0),Color("#c8bea1"))
		add(s,point(13,i,side),point(13,i+1,side),Vector3(0,-.542,.036),Color("#84915d"))
	s.generate_normals()
	s.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.92
	s.set_material(mat)
	var result:=s.commit()
	cache[side]=result
	return result

static func point(j:int,i:int,side:String)->Vector3:
	var a:=TAU*(i%SIDES)/float(SIDES)
	var p:Array=PROFILE[j]
	var mirror:float=-1.0 if side=="L" else 1.0
	var y:=float(p[0])
	if j==4 or j==5:
		y+=.012*sin(3.0*a*mirror+.4)+.007*cos(5.0*a+.3*mirror)
	var bulge:=1.0+.035*cos(3.0*a+.5*mirror)
	return Vector3(sin(a)*p[1]*bulge,y,cos(a)*p[2]+p[3])

static func add(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	for v:Vector3 in [a,b,c]:
		s.set_color(color)
		s.add_vertex(v)
