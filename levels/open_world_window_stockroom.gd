extends RefCounted
## Annex on the STREET side of the market facade. The facade supplies its front
## wall/window; only the assigned scripted walker may traverse the interior.
const FOOTPRINT:=Rect2(2.50,9.16,2.80,2.79)
const RADIUS:=.28
const COVER:Array[AABB]=[
	AABB(Vector3(2.50,0,9.16),Vector3(.14,2.79,2.79)),
	AABB(Vector3(5.16,0,9.16),Vector3(.14,2.79,2.79)),
	AABB(Vector3(2.64,0,11.81),Vector3(2.52,2.79,.14)),
	AABB(Vector3(2.50,2.79,9.16),Vector3(2.80,.16,2.79))]
const COLORS:=["#495569","#25334c","#8b715d","#cfad84","#3c727c"]
static func build(g:Node3D)->void:
	if g.has_node("RightWindowStockroom"):return
	var root:=Node3D.new()
	root.name="RightWindowStockroom"
	g.add_child(root)
	var b:=[[],[],[],[],[]]
	for v:AABB in COVER:
		_add(b,0,v.get_center(),v.size)
		g.map_boxes.append(v)
		g.d1_opaque_spawn_cover.append(v)
	# Shelving is pinned to the right wall, not across the authored x=3.9 lane.
	for z:float in [9.50,11.32]:
		_add(b,1,Vector3(5.03,.85,z),Vector3(.07,1.70,.07))
	for y:float in [.30,.95,1.60]:
		_add(b,1,Vector3(4.94,y,10.41),Vector3(.43,.055,1.93))
	for i in 5:
		var center:=Vector3(4.94,.52 if i<3 else 1.17,9.82+float(i%3)*.52)
		_add(b,2 if i%2==0 else 3,center,Vector3(.34,.36,.43))
		_add(b,3 if i%2==0 else 2,center+Vector3(-.173,0,0),Vector3(.015,.36,.048))
	# Rear wall wainscot and framing make the stockroom read through the opening.
	_add(b,4,Vector3(3.90,.5,11.79),Vector3(2.51,.96,.03))
	_add(b,1,Vector3(3.90,1.02,11.77),Vector3(2.51,.055,.03))
	for i in COLORS.size():
		if b[i].is_empty():continue
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(COLORS[i])
		var cube:=BoxMesh.new()
		cube.material=mat
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=cube
		mm.instance_count=b[i].size()
		for j in b[i].size():mm.set_instance_transform(j,b[i][j])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		root.add_child(batch)

static func _add(b:Array,i:int,p:Vector3,size:Vector3)->void:
	b[i].append(Transform3D(Basis.from_scale(size),p))

static func contains(p:Vector3)->bool:
	return p.x>=FOOTPRINT.position.x and p.x<=FOOTPRINT.end.x and p.z>=FOOTPRINT.position.y and p.z<=FOOTPRINT.end.y

static func constrain(old:Vector3,target:Vector3)->Vector3:
	var pad:=FOOTPRINT.grow(RADIUS)
	var a:=Vector2(old.x,old.z)
	var dst:=Vector2(target.x,target.z)
	if not pad.intersects(Rect2(a,Vector2.ZERO).expand(dst),true):return target
	# Swept, axis-separated: approaching either face clamps on that face, then
	# keeps the tangential movement. Substeps prevent a diagonal corner skip.
	var steps:=maxi(1,ceili(a.distance_to(dst)/.16))
	var inc:=(dst-a)/float(steps)
	for k in steps:
		var nx:=a.x+inc.x
		if a.y>pad.position.y and a.y<pad.end.y:
			if a.x<=pad.position.x and nx>pad.position.x:nx=pad.position.x
			elif a.x>=pad.end.x and nx<pad.end.x:nx=pad.end.x
		a.x=nx
		var nz:=a.y+inc.y
		if a.x>pad.position.x and a.x<pad.end.x:
			if a.y<=pad.position.y and nz>pad.position.y:nz=pad.position.y
			elif a.y>=pad.end.y and nz<pad.end.y:nz=pad.end.y
		a.y=nz
	return Vector3(a.x,target.y,a.y)
