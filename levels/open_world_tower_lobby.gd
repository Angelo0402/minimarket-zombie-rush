extends RefCounted
## Ground floor of the north tower. Geometry and solid walls share one layout.
const WALLS = [
	[8.52,1.65,80.9,.24,3.3,3.8],[8.52,1.65,87.1,.24,3.3,3.8],
	[12,1.65,79.1,7.2,3.3,.2],[12,1.65,88.9,7.2,3.3,.2],
	[15.55,1.65,84,.2,3.3,10],[12,3.45,84,7.4,.3,10],
	[13.35,.50,80.35,2.25,1.,.72],[12.50,.26,87.92,2.5,.52,.6]
]
const COLORS = ["#314553","#aaa394","#172935","#53828a","#c69063","#8ed9dc","#6c706e"]
static func solids()->Array[AABB]:
	var result:Array[AABB]=[]
	for v in WALLS:
		var size:=Vector3(v[3],v[4],v[5])
		result.append(AABB(Vector3(v[0],v[1],v[2])-size*.5,size))
	return result

static func add(b:Array,i:int,p:Vector3,size:Vector3)->void:
	b[i].append(Transform3D(Basis.from_scale(size),p))

static func build(g:Node3D)->void:
	if g.has_node("NorthTowerLobby"): return
	var root:=Node3D.new()
	root.name="NorthTowerLobby"
	g.add_child(root)
	var b:Array=[[],[],[],[],[],[],[]]
	var walls:=solids()
	for i in walls.size():
		var w:=walls[i]
		add(b,4 if i>=6 else 0,w.get_center(),w.size)
	add(b,1,Vector3(12,.057,84),Vector3(7.2,.015,9.6))
	# Upper storeys are facade only. Ground entrance remains open.
	add(b,0,Vector3(12.15,8.05,84),Vector3(7.45,9.,9.95))
	for y in [4.8,7.1,9.4,11.7]:
		for z in [80.3,82.7,85.1,87.5]:
			add(b,2,Vector3(8.37,y,z),Vector3(.11,1.36,1.76))
			add(b,3,Vector3(8.30,y,z),Vector3(.06,1.18,1.53))
		add(b,6,Vector3(8.27,y-.77,84),Vector3(.28,.14,10))
	for z in [81.,87.]:
		add(b,3,Vector3(8.37,1.63,z),Vector3(.065,1.83,2.93))
	add(b,4,Vector3(8.0,2.95,84),Vector3(1.1,.16,2.9))
	add(b,5,Vector3(7.48,2.87,84),Vector3(.08,.08,2.9))
	# Unpowered lift behind wall line: no travel button until floors exist.
	for z in [83.5,84.5]:
		add(b,6,Vector3(15.38,1.25,z),Vector3(.11,2.48,.96))
	add(b,5,Vector3(15.36,2.63,84),Vector3(.1,.10,.70))
	for z in [82.,86.]:
		add(b,5,Vector3(12,3.27,z),Vector3(2.5,.045,.12))
	for i in b.size():
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(COLORS[i])
		if i==5:
			m.emission_enabled=true
			m.emission=m.albedo_color
		var cube:=BoxMesh.new()
		cube.material=m
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=cube
		mm.instance_count=b[i].size()
		for k in b[i].size(): mm.set_instance_transform(k,b[i][k])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
