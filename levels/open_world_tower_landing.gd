extends RefCounted
## Isolated second-floor landing; only reveal its geometry while upstairs.
const ORIGIN:=Vector3(59.5,0,84.5)
const VIEW_WALLS:Array[AABB]=[
	AABB(Vector3(54.96,0,80),Vector3(.12,3.2,9)),
	AABB(Vector3(63.92,0,80),Vector3(.12,3.2,9)),
	AABB(Vector3(55,0,79.96),Vector3(9,3.2,.12)),
	AABB(Vector3(55,0,88.92),Vector3(9,3.2,.12))
]
const CABINETS:=[Vector2(62.8,81.4),Vector2(62.8,83.1)]
static func build(g:Node3D)->Node3D:
	var root:=Node3D.new()
	root.name="TowerArcadeLanding"
	root.position=ORIGIN
	root.visible=false
	g.add_child(root)
	var palette:=["#272433","#48445b","#442958","#181927","#35ccda","#fa5893","#9b8d88"]
	var b:=[[],[],[],[],[],[],[]]
	add(b,0,0,-0.1,0,9,.2,9)
	add(b,1,0,3.3,0,9,.16,9)
	for d in [-1.,1.]:
		add(b,2,d*4.48,1.6,0,.12,3.2,9)
		add(b,1,0,1.6,d*4.48,9,3.2,.12)
		add(b,4,0,2.62,d*4.37,8.75,.045,.05)
	for z in [-.98,-.02]:
		add(b,6,-4.36,1.25,z,.08,2.5,.92)
	add(b,5,-4.28,2.63,-.5,.06,.12,1.95)
	for i in CABINETS.size():
		var pos:Vector2=CABINETS[i]-Vector2(ORIGIN.x,ORIGIN.z)
		add(b,3,pos.x,.75,pos.y,.90,1.5,1.18)
		add(b,1,pos.x-.18,1.35,pos.y,.68,.90,1.12)
		add(b,4+i,pos.x-.54,1.50,pos.y,.03,.38,.81)
		add(b,3,pos.x-.48,.94,pos.y,.27,.18,1.10)
		add(b,5-i,pos.x-.54,1.05,pos.y-.25,.065,.13,.065)
	for i in palette.size():
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(palette[i])
		if i==4 or i==5:
			m.emission_enabled=true
			m.emission=m.albedo_color
		var box:=BoxMesh.new()
		box.material=m
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=box
		mm.instance_count=b[i].size()
		for n in b[i].size(): mm.set_instance_transform(n,b[i][n])
		var mesh:=MultiMeshInstance3D.new()
		mesh.multimesh=mm
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	return root

static func add(b:Array,i:int,x:float,y:float,z:float,w:float,h:float,d:float)->void:
	b[i].append(Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))

static func valid(p:Vector3)->bool:
	if p.x<55.45 or p.x>63.55 or p.z<80.45 or p.z>88.55:return false
	for c in CABINETS:
		if absf(p.x-c.x)<.94 and absf(p.z-c.y)<.88:return false
	return true

static func constrain(old:Vector3,target:Vector3)->Vector3:
	var p:=old
	var n:=maxi(1,ceili(old.distance_to(target)/.2))
	var delta:=(target-old)/float(n)
	for i in n:
		var q:=p+Vector3(delta.x,0,0)
		if valid(q):p=q
		q=p+Vector3(0,0,delta.z)
		if valid(q):p=q
	return p
