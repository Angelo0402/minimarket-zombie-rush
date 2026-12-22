extends RefCounted
## Original Firehound skin. Coordinates are in actor rest space (+Z forward).
static func build(rig:Skeleton3D)->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.92
	s.set_material(mat)
	var chest:=rig.find_bone("Chest")
	var head:=rig.find_bone("Head")
	var tail:=rig.find_bone("Tail")
	if mini(chest,mini(head,tail))<0: return null
	# One connected axial surface: tail tip, hips, rib cage, neck, skull and muzzle.
	var rings:Array=[]
	for q in [[-.79,.57,.012,.015,tail,tail,0.],[-.69,.61,.052,.044,tail,chest,.12],[-.52,.59,.12,.11,tail,chest,.86],[-.37,.59,.206,.17,chest,chest,0.],[-.14,.62,.22,.18,chest,chest,0.],[.13,.65,.247,.239,chest,chest,0.],[.31,.68,.225,.23,chest,head,.09],[.44,.755,.147,.147,chest,head,.50],[.54,.806,.143,.143,head,chest,.05],[.65,.789,.134,.122,head,head,0.],[.73,.75,.098,.077,head,head,0.],[.86,.745,.079,.051,head,head,0.],[.912,.744,.014,.015,head,head,0.]]:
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
		_tube(s,[[h+Vector3.UP*.06,.07,.09,chest,thigh,.32],[h,.09,.112,chest,thigh,.76],[h.lerp(k,.52),.079,.088,thigh,shin,.08],[k,.061,.068,thigh,shin,.56],[k.lerp(p,.42),.052,.054,shin,thigh,.05],[p+Vector3.UP*.035,.049,.052,shin,paw,.4],[p+Vector3.FORWARD*-.038,.069,.096,shin,paw,.93],[p+Vector3(0,-.033,.043),.056,.077,paw,paw,0.],[p+Vector3(0,-.041,.043),.017,.028,paw,paw,0.]],true)
	s.generate_normals()
	s.index()
	return s.commit()

static func _tube(s:SurfaceTool,rings:Array,leg:bool)->void:
	const N:=12
	for i in rings.size()-1:
		for j in N:
			for offset in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				_vertex(s,rings[i+offset.x],(j+offset.y)%N,i+offset.x,leg)
	for cap in [0,rings.size()-1]:
		for j in range(1,N-1):
			var triangle: Array = [0,j,j+1] if cap==0 else [0,j+1,j]
			for k in triangle: _vertex(s,rings[cap],k,cap,leg)

static func _vertex(s:SurfaceTool,r:Array,side:int,i:int,leg:bool)->void:
	var a:=TAU*float(side)/12.
	var v:=Vector3(cos(a)*float(r[1]),0,sin(a)*float(r[2])) if leg else Vector3(cos(a)*float(r[1]),sin(a)*float(r[2]),0)
	var w:=float(r[5])
	s.set_bones(PackedInt32Array([r[3],r[4],0,0]))
	s.set_weights(PackedFloat32Array([1.-w,w,0.,0.]))
	s.set_color(Color("#292326").lerp(Color("#715244"),.48+.34*sin(a)+.10*cos(2.*a+float(i))))
	s.add_vertex(r[0]+v)
