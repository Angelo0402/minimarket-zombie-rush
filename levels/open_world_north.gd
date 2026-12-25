extends RefCounted
## North street, in world coordinates. No changes to the round director.
const YARD = preload("res://levels/open_world_service_yard.gd")
const EXTENSION = preload("res://levels/open_world_north_extension.gd")
const FROZEN_APPROACH=preload("res://levels/open_world_frozen_approach.gd")
const FROZEN_DEPOT=preload("res://levels/open_world_frozen_depot.gd")
const TOWER = preload("res://levels/open_world_tower_lobby.gd")
const WET = preload("res://levels/north_street_wet.gd")
const COLORS = ["#30363e","#62646a","#a18b77","#334652","#795650","#233540","#3c707a","#efa35d","#72cad1","#c4b897","#62615a","#333037"]
const LOTS = [
	[-1,70.,9.,5.6,2],[1,71.,10.,8.,4],[-1,83.,12.,9.4,4],
	[-1,98.,13.,6.8,3],[1,99.,14.,11.,3]
]

static func _box(b:Array, mat:int, p:Vector3, s:Vector3)->void:
	b[mat].append(Transform3D(Basis.from_scale(s),p))

static func _lot_box(l:Array)->AABB:
	return AABB(Vector3(float(l[0])*12.2-3.8,0,float(l[1])-float(l[2])*.5),Vector3(7.6,float(l[3]),float(l[2])))

static var _solid_cache:Array[AABB]=[]

static func _solids()->Array[AABB]:
	if not _solid_cache.is_empty(): return _solid_cache
	var a:Array[AABB]=[]
	for l in LOTS: a.append(_lot_box(l))
	a.append_array(TOWER.solids())
	a.append_array(EXTENSION.solids())
	a.append_array(YARD.solids())
	a.append_array(FROZEN_APPROACH.solids())
	a.append_array(FROZEN_DEPOT.solids())
	a.append_array(preload("res://levels/open_world_metro_entry.gd").solids())
	# Small outdoor fixtures; feet and projectiles use the same footprints.
	for z in [70.,82.,94.,106.]:
		for d in [-1.,1.]:
			a.append(AABB(Vector3(d*5.95-.16,0,z-.16),Vector3(.32,3.45,.32)))
	_solid_cache=a
	return a

static func build(g:Node3D)->void:
	if g.has_node("OpenWorldNorth"): return
	var root:=Node3D.new()
	root.name="OpenWorldNorth"
	g.add_child(root)
	var b:Array=[]
	for i in COLORS.size(): b.append([])
	_box(b,0,Vector3(0,-.075,87.5),Vector3(32,.15,49))
	for d in [-1.,1.]:
		_box(b,1,Vector3(d*10.75,.026,88),Vector3(10.5,.052,48))
		for z in range(65,112,3):
			_box(b,0,Vector3(d*7.,.054,z),Vector3(3,.004,.025))
	for z in range(68,111,7):
		_box(b,9,Vector3(.1,.008,z),Vector3(.09,.012,2.5))
	for z in [77.,104.]:
		for x in range(-4,5):
			_box(b,9,Vector3(x,.009,z),Vector3(.36,.012,1.5))
	for l in LOTS:
		var d:=float(l[0]); var z:=float(l[1]); var depth:=float(l[2]); var h:=float(l[3])
		_box(b,int(l[4]),Vector3(d*12.2,h*.5,z),Vector3(7.6,h,depth))
		_box(b,1,Vector3(d*12.2,h+.12,z),Vector3(7.85,.24,depth+.22))
		_box(b,5,Vector3(d*12.9,h+.6,z+.8),Vector3(2.6,.8,2.))
		# Recessed dark entry, display glazing, metal frames and canopy edge.
		_box(b,5,Vector3(d*8.37,1.23,z-depth*.31),Vector3(.12,2.4,1.45))
		var accent:=8 if h>7 else 7
		for j in range(3):
			var wz:=z-.3+float(j)*1.08
			_box(b,5,Vector3(d*8.31,1.37,wz),Vector3(.16,1.73,1.03))
			_box(b,6,Vector3(d*8.2,1.38,wz),Vector3(.07,1.52,.89))
			_box(b,accent,Vector3(d*8.14,2.02,wz),Vector3(.04,.065,.85))
		_box(b,3,Vector3(d*7.99,2.7,z),Vector3(.95,.2,depth*.82))
		_box(b,accent,Vector3(d*7.49,2.68,z),Vector3(.045,.06,depth*.82))
		for y in range(4,int(h),3):
			for j in range(1,int(depth)-1,2):
				_box(b,5,Vector3(d*8.34,y,z-depth*.5+j),Vector3(.14,1.5,1.25))
				_box(b,6,Vector3(d*8.24,y,z-depth*.5+j),Vector3(.07,1.24,.98))
	for z in [70.,82.,94.,106.]:
		for d in [-1.,1.]:
			_box(b,5,Vector3(d*5.95,1.725,z),Vector3(.32,3.45,.32))
			_box(b,3,Vector3(d*5.35,3.45,z),Vector3(1.5,.18,.32))
			_box(b,8 if d<0 else 7,Vector3(d*4.78,3.33,z),Vector3(.56,.09,.29))
	for vol in _solids(): g.map_boxes.append(vol)
	for i in COLORS.size():
		if b[i].is_empty(): continue
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(COLORS[i])
		m.roughness=.29 if i==6 else .85
		if i in [7,8]:
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=1.4
		var mesh:=BoxMesh.new()
		mesh.material=m
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=mesh
		multi.instance_count=b[i].size()
		for j in multi.instance_count: multi.set_instance_transform(j,b[i][j])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=multi
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)
	EXTENSION.build(g,root)
	FROZEN_APPROACH.build(g)
	FROZEN_DEPOT.build(g)
	preload("res://levels/north_street_lighting.gd").install(g,root)
	YARD.build(g,root)
	WET.build(root)
	TOWER.build(g)

static func _free(p:Vector3)->bool:
	if p.z<62.55: return true
	var yard := p.x>=15.3 and p.x<=33.65 and p.z>=129.32 and p.z<=143.68
	if p.z>163.65:
		# Flat walkable approach and rail yard. Keep a capsule radius away
		# from the sheet edges; footholds, side cars and fences use the registry.
		if p.z>198.0 or absf(p.y)>1.75:return false
		var outer:=5.65 if p.z<169.70 else 7.45
		if absf(p.x)>outer:return false
	elif preload("res://levels/open_world_expand.gd").contains(p):
		pass
	elif not yard and absf(p.x)>(2.45 if p.z<64.5 else 15.65): return false
	for v in _solids():
		if v.position.y>p.y+1.75 or v.end.y<p.y: continue
		if p.x>v.position.x-.32 and p.x<v.end.x+.32 and p.z>v.position.z-.32 and p.z<v.end.z+.32: return false
	return true

static func constrain(old:Vector3,target:Vector3)->Vector3:
	if maxf(old.z,target.z)<62.55: return target
	var p:=Vector3(old.x,target.y,old.z)
	var steps:=maxi(1,ceili(Vector2(target.x-old.x,target.z-old.z).length()/.25))
	var delta:=(target-old)/float(steps)
	for i in steps:
		var x:=p+Vector3(delta.x,0,0)
		if _free(x): p=x
		var z:=p+Vector3(0,0,delta.z)
		if _free(z): p=z
	return p
