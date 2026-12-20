extends RefCounted
## Original D1 maintenance foreman. Uses the existing native rig; the rooftop
## boss remains visually unchanged. Only three reusable draw surfaces.
static var _mesh_cache: Dictionary={}
static var _surface: StandardMaterial3D

static func install(actor:Node3D)->bool:
	if not actor.get_meta(&"d1_boss",false):
		return false
	var rig:=actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig==null:
		return false
	var head:=rig.get_node_or_null("Visual_Head") as Node3D
	var torso:=rig.get_node_or_null("Visual_Spine") as Node3D
	var right:=rig.get_node_or_null("Visual_Arm_R") as Node3D
	if head==null or torso==null or right==null:
		return false
	if head.has_node("ForemanHelmetAndFace"):
		return true
	# Preserve the approved hardhat/vest. All new face geometry is below
	# its existing y=.386 brim.
	_build_into(head,"ForemanHelmetAndFace",0)
	_build_into(torso,"ForemanAsymmetricHarness",1)
	_build_into(right,"ForemanWeatheredPauldron",2)
	return true

static func _build_into(parent:Node3D,label:String,kind:int)->void:
	if not _mesh_cache.has(kind):
		_mesh_cache[kind]=_build(kind)
	var shape:=MeshInstance3D.new()
	shape.name=label
	shape.mesh=_mesh_cache[kind]
	parent.add_child(shape)

static func _build(kind:int)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind==0:
		# Bent half-visor debris attaches under the original brim.
		_form(st,Vector3(.222,.327,.314),Vector3(.145,.071,.125),Color("#6a6150"),-.27)
		_form(st,Vector3(.274,.285,.310),Vector3(.073,.091,.071),Color("#706d5b"),-.33)
		_form(st,Vector3(.231,.306,.374),Vector3(.072,.024,.021),Color("#a29068"),-.42)
		_form(st,Vector3(.098,.251,.307),Vector3(.234,.072,.093),Color("#394738"),-.25)
		_form(st,Vector3(-.121,.247,.309),Vector3(.219,.062,.090),Color("#525945"),.18)
		_form(st,Vector3(-.054,.015,.295),Vector3(.42,.173,.158),Color("#75744f"),-.12)
		_form(st,Vector3(-.010,.043,.375),Vector3(.251,.060,.041),Color("#442e32"),-.18)
		_form(st,Vector3(-.104,.054,.398),Vector3(.061,.046,.023),Color("#c1ab7c"),-.18)
		_form(st,Vector3(.049,.058,.391),Vector3(.051,.042,.026),Color("#b4a178"),-.21)
		_form(st,Vector3(.169,.122,.328),Vector3(.052,.125,.043),Color("#77484a"),-.35)
	elif kind==1:
		_form(st,Vector3(.067,.926,-.204),Vector3(.132,.509,.100),Color("#655948"),-.63)
		_form(st,Vector3(-.159,.899,-.235),Vector3(.296,.260,.160),Color("#5d4938"),.12)
		_form(st,Vector3(-.159,.951,-.295),Vector3(.238,.098,.079),Color("#9c6b41"),.11)
		_form(st,Vector3(-.132,.890,-.322),Vector3(.061,.073,.041),Color("#a09062"),.12)
		_form(st,Vector3(.265,1.082,.221),Vector3(.108,.257,.119),Color("#3e484b"),-.18)
		_form(st,Vector3(.241,1.248,.224),Vector3(.035,.181,.035),Color("#5d594b"),-.11)
		_form(st,Vector3(.250,1.14,.286),Vector3(.073,.064,.028),Color("#a9996d"),-.18)
		# Broken reflective tape: matte color accents on one side of the vest.
		_form(st,Vector3(.112,.911,.246),Vector3(.171,.050,.037),Color("#a6864f"),-.13)
		_form(st,Vector3(.187,.903,.248),Vector3(.042,.047,.025),Color("#514b3c"),.17)
		_form(st,Vector3(.132,.872,.243),Vector3(.130,.019,.021),Color("#504735"),-.10)
	else:
		# Heavier uneven work pad on the right, fit within the original shell.
		_form(st,Vector3(.010,-.040,.012),Vector3(.363,.256,.359),Color("#655643"),-.20)
		_form(st,Vector3(.055,-.064,.128),Vector3(.252,.125,.181),Color("#8b724e"),-.24)
		_form(st,Vector3(.077,-.087,.198),Vector3(.146,.065,.075),Color("#b09a70"),-.30)
		_form(st,Vector3(-.071,-.150,-.027),Vector3(.132,.148,.177),Color("#4d4944"),-.20)
		_form(st,Vector3(.008,-.102,.173),Vector3(.054,.123,.028),Color("#4f4b40"),.14)
		_form(st,Vector3(.127,-.080,.164),Vector3(.067,.035,.052),Color("#6c6553"),-.26)
	if _surface==null:
		_surface=StandardMaterial3D.new()
		_surface.vertex_color_use_as_albedo=true
		_surface.roughness=.82
		_surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(_surface)
	return st.commit()

static func _form(st:SurfaceTool,center:Vector3,size:Vector3,tint:Color,angle:float)->void:
	var basis:=Basis(Vector3.BACK,angle)
	for row in range(4):
		for i in range(8):
			var a:=_point(row,i)
			var b:=_point(row+1,i)
			var c:=_point(row+1,i+1)
			var d:=_point(row,i+1)
			var half:=size*.5
			if row>0:
				_tri(st,basis*(a*half),basis*(d*half),basis*(c*half),center,tint)
			if row<3:
				_tri(st,basis*(a*half),basis*(c*half),basis*(b*half),center,tint)

static func _point(row:int,sector:int)->Vector3:
	var p:=PI*float(row)/4.0
	var t:=TAU*float(sector)/8.0
	var x:=sin(p)*cos(t)
	var y:=cos(p)
	var z:=sin(p)*sin(t)
	return Vector3(signf(x)*pow(absf(x),.66),signf(y)*pow(absf(y),.66),signf(z)*pow(absf(z),.66))

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,center:Vector3,tint:Color)->void:
	var n:=(b-a).cross(c-a).normalized()
	if n.dot(a+b+c)<0:
		n=-n
	for point in [a,b,c]:
		st.set_normal(n)
		st.set_color(tint)
		st.add_vertex(center+point)
