extends RefCounted
## D1 expansion tranche: two south connections, a service road loop and a
## public square. Existing doors, campaign gate, and west lane remain intact.

const START_Z:=31.7
const END_Z:=62.55
const NorthStreet=preload("res://levels/mercer_north_street.gd")
const EAST:=14.9
const WEST:=-14.86
const R:=0.28
## center x, center z, width, length, height, key. These match visible solids.
const COVER:=[
	Vector4(0.0,33.48,15.0,1.2), # backs of original street's shutter row
	Vector4(0.6,41.75,6.4,4.65), # loading island
	Vector4(-7.22,44.25,2.15,4.22), # wreck actually blocks movement/fire
	Vector4(8.0,43.65,1.4,3.5), # recycling station
	Vector4(-11.35,54.70,2.36,3.10), # florist booth
	Vector4(7.45,57.0,2.50,2.32), # service bay
	Vector4(0.35,55.10,3.35,2.18), # raised plaza planter
	Vector4(-15.18,48.55,0.50,31.62),
	Vector4(15.15,48.55,0.50,31.62),
	Vector4(-8.9,63.12,12.2,0.72),
	Vector4(8.9,63.12,12.2,0.72)
]
const HEIGHT:=[4.2,1.35,1.33,1.12,2.47,1.45,0.76,2.65,2.65,5.40,5.40]
const WAYPOINTS:=[
	Vector2(-10.45,30.85),Vector2(10.45,30.85),
	Vector2(-10.45,35.45),Vector2(10.45,35.45),
	Vector2(-4.9,38.0),Vector2(5.3,38.0),
	Vector2(-4.9,45.7),Vector2(5.3,45.4),
	Vector2(-10.1,47.4),Vector2(10.2,47.4),
	Vector2(-2.8,52.8),Vector2(3.3,52.8),
	Vector2(-2.8,58.4),Vector2(3.3,58.4),
	Vector2(-12.98,50.55),Vector2(-9.4,54.8),
	Vector2(9.54,54.8),Vector2(5.8,60.0)
]
const COLORS:Dictionary={
	"tarmac":"#323b48","cement":"#59636d","crack":"#222c36","lane":"#cbb777",
	"grate":"#334048","drain":"#172c31","paving":"#626366","paving2":"#51565d",
	"paving3":"#6c6761","stone":"#514c50","mortar":"#7b7070","wood":"#68514d",
	"brush":"#394555","blue":"#355d78","glass":"#233846","steel":"#656c71",
	"steel_light":"#8b999b","black":"#1e2528","red":"#8e4b48","lamp":"#ffce81",
	"green":"#3b594f","foliage":"#587250","paper":"#b8a691","white":"#d5dcd6",
	"brick":"#685051","plum":"#493b53","rust":"#a06647","bag":"#52605d",
	"leaf":"#6c7657","mint":"#8ae1d7","neon":"#f3ba79","poster":"#47546a"
}

static func extents(old:Vector3,p:Vector3,north_open:=false,north_window_owner:=false)->Vector3:
	var out:=p
	out.z=minf(out.z,NorthStreet.END_Z if north_open else END_Z)
	if out.z>START_Z or old.z>START_Z:
		out.x=clampf(out.x,WEST,EAST)
		if crosses(old,out,R,north_open,north_window_owner):
			var only_z:=Vector3(old.x,out.y,out.z)
			var only_x:=Vector3(out.x,out.y,old.z)
			if not crosses(old,only_z,R,north_open,north_window_owner):
				return only_z
			if not crosses(old,only_x,R,north_open,north_window_owner):
				return only_x
			return old
	return out

static func box_for(i:int)->AABB:
	var c:Vector4=COVER[i]
	var h:float=HEIGHT[i]
	return AABB(Vector3(c.x-c.z*0.5,0,c.y-c.w*0.5),Vector3(c.z,h,c.w))

static func crosses(a:Vector3,b:Vector3,radius:=0.0,north_open:=false,north_window_owner:=false)->bool:
	if maxf(a.z,b.z)<32.6:
		return false
	var aa:=Vector3(a.x,0.55,a.z)
	var bb:=Vector3(b.x,0.55,b.z)
	for i in range(COVER.size()):
		var rect:=box_for(i)
		if radius>0.0:
			rect=rect.grow(radius)
		if rect.has_point(bb) or (aa.distance_squared_to(bb)>0.000001 and rect.intersects_segment(aa,bb)!=null):
			return true
	if north_open and maxf(a.z,b.z)>=62.8:
		if not north_window_owner and maxf(a.z,b.z)>=72.90:
			var sill:AABB=NorthStreet.WINDOW_CROSSING.grow(radius)
			if sill.has_point(bb) or (aa.distance_squared_to(bb)>0.000001 and sill.intersects_segment(aa,bb)!=null):
				return true
		for boundary:AABB in NorthStreet.SOLIDS:
			var rect:=AABB(boundary.position-Vector3(radius,0,radius),boundary.size+Vector3(radius*2.0,0,radius*2.0))
			if rect.has_point(bb) or (aa.distance_squared_to(bb)>0.000001 and rect.intersects_segment(aa,bb)!=null):
				return true
	return false

static func point(v:Vector2)->Vector3:
	return Vector3(v.x,0.0,v.y)

static func next_waypoint(from:Vector3,to:Vector3,north_open:=false)->Vector3:
	# Small authored visibility graph. Cached per actor by heading(), below.
	var points:Array=WAYPOINTS+NorthStreet.WAYPOINTS if north_open and maxf(from.z,to.z)>END_Z-1.0 else WAYPOINTS
	var n:=points.size()+2
	var pts:Array[Vector3]=[from]
	for waypoint in points:
		pts.append(point(waypoint))
	pts.append(to)
	var dist:=PackedFloat32Array()
	dist.resize(n)
	dist.fill(INF)
	dist[0]=0
	var done:=PackedByteArray()
	done.resize(n)
	var prev:=PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	for i in range(n):
		var current:=-1
		for j in range(n):
			if done[j]==0 and (current<0 or dist[j]<dist[current]):
				current=j
		if current<0 or is_inf(dist[current]) or current==n-1:
			break
		done[current]=1
		for j in range(1,n):
			if done[j]!=0 or j==current or crosses(pts[current],pts[j],R+0.09,north_open):
				continue
			var trial:=dist[current]+pts[current].distance_to(pts[j])
			if trial<dist[j]:
				dist[j]=trial
				prev[j]=current
	if prev[n-1]<0:
		return from
	var k:=n-1
	while prev[k]>0:
		k=prev[k]
	return pts[k]

static func heading(actor:Node3D,goal:Vector3,clock:float,north_open:=false)->Vector3:
	var now:=actor.position
	if not crosses(now,goal,R+0.06,north_open):
		return goal-now
	var cached:Vector3=actor.get_meta("market_block_path",Vector3.INF)
	var until:float=actor.get_meta("market_block_retry",0.0)
	if clock<until and cached.is_finite() and (cached.distance_squared_to(now)<0.002 or (cached.distance_squared_to(now)>0.11 and not crosses(now,cached,R+0.04,north_open))):
		return cached-now
	cached=next_waypoint(now,goal,north_open)
	actor.set_meta("market_block_path",cached)
	actor.set_meta("market_block_retry",clock+0.40)
	return cached-now

static func put(b:Array,key:String,p:Vector3,s:Vector3)->void:
	b.append([Transform3D(Basis.from_scale(s),p),Color(COLORS[key])])

static func batch(root:Node3D,b:Array,key:String,lit:=true)->void:
	if b.is_empty():
		return
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=BoxMesh.new()
	mesh.instance_count=b.size()
	for i in range(b.size()):
		mesh.set_instance_transform(i,b[i][0])
		mesh.set_instance_color(i,b[i][1])
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=0.83
	if not lit:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var n:=MultiMeshInstance3D.new()
	n.name=key
	n.multimesh=mesh
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)

static func label(root:Node3D,p:Vector3,words:String,pixel:float,color:String,turn:=0.0)->void:
	var n:=Label3D.new()
	n.text=words
	n.position=p
	n.rotation.y=turn
	n.modulate=Color(COLORS[color])
	n.font_size=48
	n.outline_size=4
	n.outline_modulate=Color("#29282b")
	n.pixel_size=pixel
	n.shaded=false
	root.add_child(n)

static func wear(b:Array)->void:
	for at:Vector2 in [Vector2(-12.2,38.75),Vector2(12.4,39.6),Vector2(11.4,46.3),Vector2(-5.0,45.67)]:
		put(b,"brush",Vector3(at.x,-0.013,at.y),Vector3(1.21,0.021,0.48))
		put(b,"brush",Vector3(at.x+0.17,-0.011,at.y-0.12),Vector3(0.71,0.018,0.42))
		put(b,"blue",Vector3(at.x+0.31,0.001,at.y),Vector3(0.44,0.012,0.093))
	for i in range(90):
		var x:=-13.4+float(i*173%264)/10.0
		var z:=34.5+float(i*71%272)/10.0
		var y:=0.007
		var key:="crack" if i%6<4 else "paper" if i%6==4 else "leaf"
		var sz:=Vector3(0.21+0.017*float(i%4),0.006,0.031) if key=="crack" else Vector3(0.16,0.008,0.104)
		put(b,key,Vector3(x,y,z),sz)
		if i%7==0:
			put(b,"crack",Vector3(x+0.08,y,z-0.057),Vector3(0.031,0.006,0.135))
	for i in range(13):
		var z:=35.3+1.18*float(i)
		for x in [-11.34,11.34]:
			put(b,"lane",Vector3(float(x),0.011,z),Vector3(0.085,0.009,0.45))
	for end in range(3):
		var z:=35.7+7.05*float(end)
		for i in range(3):
			var x:=-12.05+float(i)*0.76
			put(b,"cement",Vector3(x,0.010,z),Vector3(0.54,0.013,0.095))
	for i in range(12):
		var x:=-5.5+float(i)
		for z in [34.26,49.34]:
			put(b,"paper",Vector3(x,0.014,float(z)),Vector3(0.65,0.012,0.158))
	for z in [35.1,44.1,51.4,60.6]:
		for x in [-12.92,13.05]:
			put(b,"grate",Vector3(float(x),0.012,float(z)),Vector3(0.65,0.024,0.49))
			for j in range(6):
				put(b,"drain",Vector3(float(x)-0.24+0.095*float(j),0.028,float(z)),Vector3(0.046,0.009,0.39))

static func service(root:Node3D,b:Array,l:Array)->void:
	# Back of original block has indexed shutters, an alley name and number plate.
	put(b,"brick",Vector3(0,1.72,33.87),Vector3(14.99,3.44,0.39))
	for x in [-5.8,-2.05,1.71,5.57]:
		put(b,"brush",Vector3(float(x),1.38,34.095),Vector3(2.42,2.28,0.085))
		put(b,"steel",Vector3(float(x),2.64,34.14),Vector3(2.54,0.21,0.158))
		for y in range(12):
			put(b,"steel_light",Vector3(float(x),0.28+0.168*float(y),34.154),Vector3(2.33,0.019,0.024))
		put(b,"poster",Vector3(float(x)+0.66,1.25,34.176),Vector3(0.48,0.43,0.040))
		put(b,"paper",Vector3(float(x)+0.66,1.29,34.202),Vector3(0.33,0.062,0.010))
	for x in [-6.64,-1.54,4.83]:
		put(l,"lamp",Vector3(float(x),2.87,34.18),Vector3(0.24,0.096,0.08))
	label(root,Vector3(0,3.09,34.095),"MERCER SERVICE AVE.",0.008,"white")
	label(root,Vector3(-5.79,0.87,34.183),"03",0.004,"white")
	# The loading island is walk-around, with real cover and painted corners.
	put(b,"stone",Vector3(0.6,0.41,41.75),Vector3(6.4,0.82,4.65))
	put(b,"mortar",Vector3(0.6,0.85,41.75),Vector3(6.48,0.14,4.68))
	for x in [-2.4,3.6]:
		for z in [39.54,43.96]:
			put(b,"lane",Vector3(float(x),0.80,float(z)),Vector3(0.25,0.075,0.36))
			put(b,"black",Vector3(float(x)+0.089,0.837,float(z)),Vector3(0.038,0.026,0.375))
	for i in range(5):
		var x:=-1.9+float(i)*1.07
		put(b,"wood",Vector3(x,1.12,41.45),Vector3(0.81,0.51,0.88))
		put(b,"paper",Vector3(x,1.12,41.914),Vector3(0.41,0.13,0.025))
		put(b,"steel",Vector3(x+0.28,1.16,41.926),Vector3(0.106,0.24,0.019))
	# Wreck chassis with windows and visible bumper. No fake entry prompt.
	var w:=Vector3(-7.22,0,44.25)
	put(b,"red",w+Vector3(0,0.42,0),Vector3(2.15,0.53,4.22))
	put(b,"glass",w+Vector3(0,0.91,0.22),Vector3(1.58,0.53,1.62))
	put(b,"rust",w+Vector3(0,1.19,0.24),Vector3(1.65,0.145,1.50))
	for s in [-1,1]:
		for end in [-1,1]:
			put(b,"black",w+Vector3(0.94*s,0.23,1.30*end),Vector3(0.22,0.49,0.61))
			put(b,"steel_light",w+Vector3(1.052*s,0.25,1.30*end),Vector3(0.047,0.26,0.30))
			put(b,"steel",w+Vector3(0,0.37,2.054*end),Vector3(2.08,0.14,0.14))
			put(b,"rust",w+Vector3(0.77*s,0.62,2.07*end),Vector3(0.21,0.125,0.105))
	for i in range(3):
		var p:=Vector3(8.0,0,42.47+1.19*float(i))
		put(b,"blue",p+Vector3.UP*0.48,Vector3(1.38,0.96,1.02))
		put(b,"green",p+Vector3.UP*0.99,Vector3(1.40,0.18,1.06))
		put(b,"paper",p+Vector3(-0.705,0.58,0),Vector3(0.037,0.24,0.34))
	label(root,Vector3(7.272,0.59,43.66),"RECYCLE",0.0022,"white",-PI/2.0)

static func plaza(root:Node3D,b:Array,l:Array)->void:
	# Distinct old pavers and a central raised planter whose real footprint matches.
	for j in range(12):
		for k in range(24):
			var x:=-14.39+1.246*float(k)
			var z:=49.16+1.14*float(j)
			var key:String=["paving","paving2","paving3","paving"][(j+3*k)%4]
			put(b,key,Vector3(x,-0.014,z),Vector3(1.226,0.026,1.117))
	put(b,"stone",Vector3(0.35,0.35,55.1),Vector3(3.35,0.70,2.18))
	put(b,"mortar",Vector3(0.35,0.73,55.1),Vector3(3.38,0.10,2.20))
	put(b,"wood",Vector3(0.35,0.79,55.1),Vector3(3.0,0.08,1.80))
	put(b,"wood",Vector3(0.35,1.24,55.10),Vector3(0.33,0.92,0.31))
	for i in range(6):
		var x:=-0.78+0.46*float(i)
		put(b,"foliage" if i%2==0 else "leaf",Vector3(x,1.68+0.13*float(i%3),55.1-0.36+float(i%2)*0.69),Vector3(0.69,0.49,0.74))
	# A small, boarded florist kiosk is identifiable from the approach and perimeter.
	put(b,"green",Vector3(-11.35,1.12,54.70),Vector3(2.36,2.24,3.10))
	put(b,"wood",Vector3(-11.35,2.31,54.70),Vector3(2.49,0.28,3.22))
	put(b,"glass",Vector3(-10.145,1.26,54.70),Vector3(0.09,1.34,2.71))
	for i in range(7):
		var z:=53.53+float(i)*0.39
		put(b,"green" if i%2==0 else "paper",Vector3(-10.087,2.17,z),Vector3(0.12,0.31,0.365))
		put(b,"wood",Vector3(-10.078,0.97,z),Vector3(0.082,0.19,0.34))
	put(l,"mint",Vector3(-10.022,1.94,54.70),Vector3(0.058,0.073,2.60))
	label(root,Vector3(-10.009,2.12,54.72),"MERCER FLORIST",0.0052,"white",PI/2.0)
	# Service booth / transit map, showing where you are without interacting.
	put(b,"poster",Vector3(7.45,0.73,57.0),Vector3(2.50,1.45,2.32))
	put(b,"steel",Vector3(7.45,1.43,57.0),Vector3(2.49,0.13,2.31))
	put(b,"brush",Vector3(7.45,0.90,55.814),Vector3(1.92,0.69,0.08))
	put(b,"paper",Vector3(7.45,0.91,55.760),Vector3(1.79,0.55,0.067))
	for i in range(5):
		put(b,"green",Vector3(6.79+0.291*float(i),0.86+0.052*float(i%2),55.715),Vector3(0.15,0.076,0.026))
	label(root,Vector3(7.44,1.12,55.713),"BUS MAP  /  04",0.0034,"black",PI)
	for x in [-11.7,-5.86,5.86,11.7]:
		var hx:=float(x)
		var facade_h:=4.48+0.38*float(int(absf(hx))%3)
		put(b,"brick" if hx>0.0 else "wood",Vector3(hx,facade_h*0.5,62.98),Vector3(5.98,facade_h,0.47))
		put(b,"stone",Vector3(hx,facade_h-0.081,62.70),Vector3(5.84,0.16,0.086))
		put(b,"mortar",Vector3(hx,2.55,62.67),Vector3(5.79,0.115,0.150))
		put(b,"mortar",Vector3(hx-2.84,2.27,62.718),Vector3(0.15,4.46,0.067))
		put(b,"glass",Vector3(hx,1.37,62.702),Vector3(3.41,1.54,0.086))
		for q in range(3):
			var ux:=hx-1.73+1.71*float(q)
			put(b,"stone",Vector3(ux,3.58,62.704),Vector3(1.15,0.99,0.067))
			put(b,"glass",Vector3(ux,3.57,62.658),Vector3(1.04,0.87,0.035))
			put(b,"steel",Vector3(ux,3.57,62.636),Vector3(0.055,0.89,0.039))
			if (q+int(absf(hx)))%3!=0:
				put(l,"lamp",Vector3(ux+0.22,3.67,62.624),Vector3(0.18,0.235,0.021))
		for tile in range(7):
			put(b,"stone",Vector3(hx+0.777*float(tile-3),0.28,62.715),Vector3(0.62,0.109,0.028))
		for q in range(4):
			put(b,"steel",Vector3(float(x)-1.25+0.83*float(q),1.37,62.649),Vector3(0.053,1.52,0.045))
			for y in [1.06,1.64]:
				if (q+int(absf(float(x))))%3!=0:
					put(l,"lamp",Vector3(float(x)-1.26+0.82*float(q),float(y),62.636),Vector3(0.4,0.22,0.038))
	label(root,Vector3(0,4.58,62.64),"SUNRISE STATION / ARCADIA",0.012,"neon",PI)
	label(root,Vector3(-9.2,2.26,62.645),"CYCLE REPAIR",0.005,"white",PI)
	label(root,Vector3(9.2,2.26,62.645),"SOUTH TRANSIT",0.005,"white",PI)

# Paint/trim on the existing masonry and high header only. The physical
# aperture x9.03..11.87, y0..2.60 and moving gate assembly remain untouched.
static func _mercer_portal_trim(b:Array)->void:
	for face in [-1.0,1.0]:
		var z:float=33.48+float(face)*.212
		for side in [-1.0,1.0]:
			var x:float=10.45+float(side)*1.72
			put(b,"stone",Vector3(x,1.38,z),Vector3(.39,2.72,.13))
			put(b,"brush",Vector3(x-side*.038,1.42,z+face*.080),Vector3(.23,2.56,.045))
			put(b,"mortar",Vector3(x+side*.132,1.39,z+face*.082),Vector3(.037,2.64,.045))
			for course in range(4):
				put(b,"steel",Vector3(x+side*.026,.31+.62*float(course),z+face*.103),Vector3(.105,.030,.024))
			put(b,"black",Vector3(x,0.147,z+face*.09),Vector3(.33,.263,.073))
			put(b,"rust",Vector3(x,2.31,z+face*.102),Vector3(.14,.38,.031))
			for band in range(3):
				put(b,"black",Vector3(x,2.18+.10*float(band),z+face*.122),Vector3(.136,.037,.017))
		put(b,"black",Vector3(10.45,2.79,z+face*.052),Vector3(2.90,.218,.14))
		put(b,"steel_light",Vector3(10.45,2.836,z+face*.124),Vector3(2.78,.035,.025))
		for join in [-1.10,-.53,.53,1.10]:
			put(b,"brush",Vector3(10.45+float(join),2.744,z+face*.131),Vector3(.061,.060,.023))

static func build(g:Node3D)->void:
	var root:=Node3D.new()
	root.name="MercerBlockExpansion"
	g.add_child(root)
	var b:Array=[]
	var l:Array=[]
	put(b,"tarmac",Vector3(0,-0.172,47.45),Vector3(30.12,0.23,31.4))
	for sn in [-1,1]:
		var s:=float(sn)
		put(b,"cement",Vector3(13.83*s,-0.036,48.03),Vector3(2.18,0.067,29.6))
		put(b,"stone",Vector3(15.18*s,1.32,48.55),Vector3(0.50,2.64,31.62))
		put(b,"steel",Vector3(14.905*s,1.87,48.55),Vector3(0.062,0.103,31.41))
		for i in range(15):
			put(b,"cement",Vector3(14.90*s,1.16,33.25+2.15*float(i)),Vector3(0.075,2.31,0.12))
		for z in [38.95,49.39,58.61]:
			put(b,"black",Vector3(14.96*s,1.32,float(z)),Vector3(0.104,2.64,0.104))
			put(l,"lamp",Vector3(14.78*s,2.6,float(z)),Vector3(0.41,0.112,0.237))
			var light:OmniLight3D=g.lamp(Vector3(13.55*s,2.31,float(z)),Color("#ffb777") if sn>0 else Color("#a0caeb"),1.3,8.7)
			light.shadow_enabled=false
	# The paid approach is read from its inset frame and existing status lamp,
	# not a floating gate name. The separate western street keeps its sign.
	label(root,Vector3(-10.5,2.37,35.41),"SERVICE AVE.",0.0056,"neon",PI)
	_mercer_portal_trim(b)
	for sx in [-8.9,8.9]:
		put(b,"stone",Vector3(float(sx),2.70,63.12),Vector3(12.2,5.40,0.72))
	put(b,"stone",Vector3(0,4.56,63.06),Vector3(5.60,0.62,0.68))
	service(root,b,l)
	plaza(root,b,l)
	wear(b)
	for i in range(COVER.size()):
		g.map_boxes.append(box_for(i))
	batch(root,b,"GroundTrimsAndBuildings")
	batch(root,l,"SignsAndPracticalLenses",false)
