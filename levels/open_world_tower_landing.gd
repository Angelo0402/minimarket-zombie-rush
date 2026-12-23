extends RefCounted
## Isolated second-floor landing; only reveal its geometry while upstairs.
const Hatch:=preload("res://levels/open_world_arcade_hatch.gd")
const WetTile:=preload("res://lighting/tower_arcade_wet_tile.gdshader")
const ORIGIN:=Vector3(59.5,0,84.5)
const VIEW_WALLS:Array[AABB]=[
	AABB(Vector3(54.96,0,74),Vector3(.12,3.2,21)),
	AABB(Vector3(70.42,0,74),Vector3(.12,3.2,21)),
	AABB(Vector3(55,0,73.96),Vector3(15.5,3.2,.12)),
	AABB(Vector3(55,0,94.92),Vector3(15.5,3.2,.12))
]
const CABINETS:=[Vector2(62.8,81.4),Vector2(62.8,83.1),Vector2(62.8,77.4),Vector2(62.8,86.8),Vector2(62.8,90.1),Vector2(62.8,92.6),Vector2(55.9,77.4),Vector2(55.9,90.1),
	Vector2(69.3,77.4),Vector2(69.3,80.1),Vector2(69.3,83.1),Vector2(69.3,86.8),Vector2(69.3,90.1),Vector2(69.3,92.6)]
static func build(g:Node3D)->Node3D:
	var root:=Node3D.new()
	root.name="TowerArcadeLanding"
	root.position=ORIGIN
	root.visible=false
	g.add_child(root)
	var palette:=["#272433","#48445b","#442958","#181927","#35ccda","#fa5893","#9b8d88"]
	var b:=[[],[],[],[],[],[],[]]
	add_floor(b)
	add(b,1,3.25,3.3,0,15.5,.16,21)
	for d in [-1.,1.]:
		add(b,2,(-4.48 if d<0 else 10.98),1.6,0,.12,3.2,21)
		add(b,1,3.25,1.6,d*10.48,15.5,3.2,.12)
		add(b,4,3.25,2.62,d*10.37,15.25,.045,.05)
	for z in [-.98,-.02]:
		add(b,6,-4.36,1.25,z,.08,2.5,.92)
	add(b,5,-4.28,2.63,-.5,.06,.12,1.95)
	for i in CABINETS.size():
		var pos:Vector2=CABINETS[i]-Vector2(ORIGIN.x,ORIGIN.z)
		var face:=1.0 if pos.x<0 else -1.0
		var glow:=4+i%2
		var accent:=5-i%2
		var height:=1.45+.09*float(i%3)
		add(b,3,pos.x,.72,pos.y,.85,1.44,1.08)
		add(b,1,pos.x+face*.15,height,pos.y,.60,.82,1.04)
		add(b,glow,pos.x+face*.46,height,pos.y,.035,.43,.78)
		add(b,2,pos.x+face*.15,height+.51,pos.y,.68,.23,1.12)
		add(b,accent,pos.x+face*.50,height+.52,pos.y,.025,.055,.72)
		add(b,3,pos.x+face*.48,.95,pos.y,.21,.13,1.02)
		add(b,accent,pos.x+face*.49,1.09,pos.y-.25,.075,.16,.075)
		for button in 3:
			add(b,glow,pos.x+face*.5,1.03,pos.y+.06+.095*button,.06,.036,.06)
		# Original screen glyphs: staggered bars over the glowing screen.
		for bar in 3:
			add(b,3,pos.x+face*.485,height-.12+.08*((bar+i)%3),pos.y-.20+.19*bar,.012,.06,.11)
	for side in [-1.,1.]:
		for row in 8:
			var z:float=-8.9+row*2.55
			add(b,1,(-4.36 if side<0 else 10.86),1.0,z,.08,1.85,.12)
			add(b,4+row%2,(-4.33 if side<0 else 10.83),2.60,z,.06,.06,1.88)
			add(b,2,side*2.12,.008,z,.12,.012,.66)
	# Acoustic panels and ceiling light housings frame the long central aisle.
	for j in 5:
		var z:float=-8.+4.*j
		for aisle_x:float in [0.,6.5]:
			add(b,3,aisle_x,3.13,z,2.36,.18,.36)
			add(b,4+j%2,aisle_x,3.02,z,1.94,.04,.13)
	for j in 14:
		add(b,2,-3.+j,1.62,10.34,.65,1.36,.12)
		add(b,4+j%2,-3.+j,1.62,10.25,.07,.30+.19*(j%4),.055)
	for i in palette.size():
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(palette[i])
		if i==4 or i==5:
			m.emission_enabled=true
			m.emission=m.albedo_color
		var box:=BoxMesh.new()
		if i==0:
			# Reuses the split-floor MultiMesh; no extra geometry, lights or draw pass.
			var wet:=ShaderMaterial.new()
			wet.shader=WetTile
			wet.set_shader_parameter("room_origin",root.global_position)
			box.material=wet
		else:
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
	Hatch.build(root)
	preload("res://levels/tower_arcade_lighting.gd").install(g,root)
	return root

static func add_floor(b:Array)->void:
	# Split only the visible floor. The landing still owns continuous movement bounds.
	var center:=Hatch.LOCAL_CENTER
	var half:=Hatch.CUTOUT_SIZE*.5
	var left:=center.x-half.x
	var right:=center.x+half.x
	var near:=center.z-half.y
	var far:=center.z+half.y
	floor_rect(b,-4.5,left,-10.5,10.5)
	floor_rect(b,right,11.0,-10.5,10.5)
	floor_rect(b,left,right,-10.5,near)
	floor_rect(b,left,right,far,10.5)

static func floor_rect(b:Array,x0:float,x1:float,z0:float,z1:float)->void:
	add(b,0,(x0+x1)*.5,-.1,(z0+z1)*.5,x1-x0,.2,z1-z0)

static func add(b:Array,i:int,x:float,y:float,z:float,w:float,h:float,d:float)->void:
	b[i].append(Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))

static func valid(p:Vector3)->bool:
	if p.x<55.45 or p.x>70.05 or p.z<74.45 or p.z>94.55:return false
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
