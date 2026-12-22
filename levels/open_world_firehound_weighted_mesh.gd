extends RefCounted
## Original Firehound skin. Coordinates are in actor rest space (+Z forward).
static func build(rig:Skeleton3D)->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(preload("res://levels/open_world_firehound_skin.gd").material())
	var chest:=rig.find_bone("Chest")
	var head:=rig.find_bone("Head")
	var tail:=rig.find_bone("Tail")
	if mini(chest,mini(head,tail))<0: return null
	# One connected axial surface: tail tip, hips, rib cage, neck, skull and muzzle.
	var rings:Array=[]
	for q in [[-.79,.46,.009,.012,tail,tail,0.],[-.70,.54,.03,.032,tail,chest,.08],[-.54,.635,.065,.068,tail,chest,.72],[-.43,.645,.162,.151,chest,chest,0.],[-.34,.647,.213,.199,chest,chest,0.],[-.24,.66,.173,.15,chest,chest,0.],[-.14,.69,.132,.116,chest,chest,0.],[-.067,.683,.154,.151,chest,chest,0.],[-.032,.675,.188,.180,chest,chest,0.],[.005,.67,.172,.184,chest,chest,0.],[.046,.674,.214,.215,chest,chest,0.],[.078,.67,.193,.21,chest,chest,0.],[.119,.674,.236,.241,chest,chest,0.],[.152,.673,.217,.233,chest,chest,0.],[.197,.678,.251,.26,chest,chest,0.],[.24,.698,.263,.284,chest,chest,0.],[.305,.715,.275,.296,chest,head,.05],[.365,.742,.224,.253,chest,head,.14],[.415,.769,.167,.184,chest,head,.37],[.472,.787,.132,.148,chest,head,.68],[.546,.808,.146,.151,head,chest,.04],[.61,.806,.153,.15,head,head,0.],[.67,.777,.145,.104,head,head,0.],[.726,.749,.099,.065,head,head,0.],[.841,.744,.082,.052,head,head,0.],[.907,.749,.058,.041,head,head,0.],[.936,.749,.026,.023,head,head,0.]]:
		rings.append([Vector3(0,q[1],q[0]),q[2],q[3],q[4],q[5],q[6]])
	_tube(s,rings,false)
	for i in 4:
		var thigh:=rig.find_bone("Leg%d"%i)
		var shin:=rig.find_bone("Lower%d"%i)
		var paw:=rig.find_bone("Paw%d"%i)
		if mini(thigh,mini(shin,paw))<0: return null
		var h:=rig.get_bone_global_rest(thigh).origin
		var k:=rig.get_bone_global_rest(shin).origin
		var p:=rig.get_bone_global_rest(paw).origin
		_tube(s,[[h+Vector3.UP*.06,.07,.09,chest,thigh,.32],[h,.09,.112,chest,thigh,.76],[h.lerp(k,.40),.093,.111,thigh,shin,.08],[k+Vector3(0,.018,-.021),.065,.081,thigh,shin,.56],[k.lerp(p,.43)+Vector3(0,0,-.027),.042,.055,shin,thigh,.05],[p+Vector3.UP*.035,.041,.045,shin,paw,.4],[p+Vector3.FORWARD*-.038,.069,.096,shin,paw,.93],[p+Vector3(0,-.033,.043),.056,.077,paw,paw,0.],[p+Vector3(0,-.041,.043),.017,.028,paw,paw,0.]],true)
	s.generate_normals()
	s.index()
	return s.commit()

static func _tube(s:SurfaceTool,rings:Array,leg:bool)->void:
	const N:=20
	for i in rings.size()-1:
		for j in N:
			for offset in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				_vertex(s,rings[i+offset.x],(j+offset.y)%N,i+offset.x,leg)
	for cap in [0,rings.size()-1]:
		for j in range(1,N-1):
			var triangle: Array = [0,j,j+1] if cap==0 else [0,j+1,j]
			for k in triangle: _vertex(s,rings[cap],k,cap,leg)

static func _vertex(s:SurfaceTool,r:Array,side:int,i:int,leg:bool)->void:
	var a:=TAU*float(side)/20.
	var v:=Vector3(cos(a)*float(r[1]),0,sin(a)*float(r[2])) if leg else Vector3(cos(a)*float(r[1]),sin(a)*float(r[2]),0)
	var w:=float(r[5])
	s.set_bones(PackedInt32Array([r[3],r[4],0,0]))
	s.set_weights(PackedFloat32Array([1.-w,w,0.,0.]))
	s.set_color(Color("#292326").lerp(Color("#715244"),.48+.34*sin(a)+.10*cos(2.*a+float(i))))
	if not leg:
		var z:float=r[0].z
		var ribs:=exp(-pow((z-.085)/.16,2.))*pow(absf(cos(a)),2.)
		v.x*=1.+ribs*.072*sin(z*83.+1.1*sin(a)+.65*signf(v.x))
		v.y+=.017*ribs*cos(z*68.+a)
	var vertex:Vector3=r[0]+v
	s.set_uv(Vector2(vertex.z,vertex.y))
	s.add_vertex(vertex)
