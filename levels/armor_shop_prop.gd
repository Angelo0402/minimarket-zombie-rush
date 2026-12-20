extends RefCounted
## Original low-poly carrier, built onto the shop counter; render only.
static var _mesh: ArrayMesh

static func display(booth:Node3D)->void:
	if booth.has_node("ArmorDisplayVest"):
		return
	if _mesh==null:
		_mesh=_build()
	var vest:=MeshInstance3D.new()
	vest.name="ArmorDisplayVest"
	vest.mesh=_mesh
	vest.position=Vector3(0.64,1.44,0.31)
	vest.rotation.y=-0.16
	vest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	booth.add_child(vest)

static func _build()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var charcoal:=Color("#343940")
	var blue:=Color("#466782")
	var edge:=Color("#7b9faa")
	var deep:=Color("#233743")
	var belt:=Color("#766b57")
	# Front and side surfaces have bevels; the V neckline is real negative space.
	_stamp(s,[Vector2(-.26,-.30),Vector2(.26,-.30),Vector2(.31,-.20),Vector2(.255,.13),Vector2(.18,.22),Vector2(-.18,.22),Vector2(-.255,.13),Vector2(-.31,-.20)],0,0.125,charcoal)
	_stamp(s,[Vector2(-.20,-.14),Vector2(.20,-.14),Vector2(.22,-.07),Vector2(.17,.11),Vector2(.11,.165),Vector2(-.11,.165),Vector2(-.17,.11),Vector2(-.22,-.07)],.086,.085,blue)
	for side in [-1.0,1.0]:
		var x:=float(side)
		var center:=Vector2(x*.203,.215)
		var strap:Array[Vector2]=[]
		for q in [Vector2(-.055,-.05),Vector2(.055,-.063),Vector2(.083,.006),Vector2(.056,.085),Vector2(-.019,.117),Vector2(-.067,.076)]:
			strap.append(Vector2(q.x*x,q.y)+center)
		_stamp(s,strap,.0,.13,deep)
		_stamp(s,_rect(x*.207,.216,.033,.061),.074,.035,belt)
		_stamp(s,_rect(x*.14,-.212,.057,.043),.075,.095,deep)
		_stamp(s,_rect(x*.285,-.095,.036,.095),.014,.153,charcoal)
	_stamp(s,_rect(0,.114,.112,.014),.137,.014,edge)
	_stamp(s,_rect(0,-.091,.177,.012),.138,.011,deep)
	_stamp(s,_rect(0,-.255,.220,.020),.077,.032,belt)
	_stamp(s,_rect(0,-.326,.21,.011),0,.162,charcoal)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.80
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	s.set_material(mat)
	return s.commit()

static func _rect(x:float,y:float,a:float,b:float)->Array[Vector2]:
	return [Vector2(x-a,y-b),Vector2(x+a,y-b),Vector2(x+a,y+b),Vector2(x-a,y+b)]

static func _stamp(s:SurfaceTool,p:Array,front:float,depth:float,color:Color)->void:
	var center:=Vector2.ZERO
	for q in p:
		center+=q
	center/=float(p.size())
	for i in p.size():
		var j:=(i+1)%p.size()
		var a:Vector2=p[i]
		var b:Vector2=p[j]
		var ia:=center+(a-center)*0.86
		var ib:=center+(b-center)*0.86
		var za:=front-depth*.26
		var zb:=front-depth
		_tri(s,Vector3(center.x,center.y,front),Vector3(ia.x,ia.y,front),Vector3(ib.x,ib.y,front),Vector3.BACK,color)
		_tri(s,Vector3(center.x,center.y,zb),Vector3(b.x,b.y,zb),Vector3(a.x,a.y,zb),Vector3.FORWARD,color.darkened(.23))
		var edge:=Vector2(b.y-a.y,a.x-b.x).normalized()
		if edge.dot((a+b)*.5-center)<0:
			edge=-edge
		var n:=Vector3(edge.x,edge.y,0.58).normalized()
		_tri(s,Vector3(ia.x,ia.y,front),Vector3(a.x,a.y,za),Vector3(b.x,b.y,za),n,color.lightened(.10))
		_tri(s,Vector3(ia.x,ia.y,front),Vector3(b.x,b.y,za),Vector3(ib.x,ib.y,front),n,color.lightened(.10))
		n=Vector3(edge.x,edge.y,0)
		_tri(s,Vector3(a.x,a.y,za),Vector3(a.x,a.y,zb),Vector3(b.x,b.y,zb),n,color.darkened(.14))
		_tri(s,Vector3(a.x,a.y,za),Vector3(b.x,b.y,zb),Vector3(b.x,b.y,za),n,color.darkened(.14))

static func _tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,n:Vector3,color:Color)->void:
	for p in [a,b,c]:
		s.set_normal(n)
		s.set_color(color)
		s.add_vertex(p)
