extends RefCounted
## Original third connected daytime neighborhood. Read-only reuse of Arcadia's
## material batching and prop primitives, not a second copy of that junction.
const A:=preload("res://levels/day_arcadia.gd")
const DRESS:=preload("res://levels/downtown_street_detail.gd")
const ASPHALT:=preload("res://levels/day_gas_asphalt.gdshader")

static func build(g:Node3D)->void:
	var r:=Node3D.new()
	r.name="DowntownMorning"
	g.add_child(r)
	var b:Dictionary={}
	var paving:=ShaderMaterial.new()
	paving.shader=ASPHALT
	var ground:=g.box(r,Vector3(0,-0.075,173.5),Vector3(44.15,0.14,41.05),paving) as MeshInstance3D
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground(b)
	_trees(g,b)
	_traffic(r,b)
	_vehicles(g,r,b)
	_middle(g,r,b)
	DRESS.dress(r,b)
	_rivera_route_desk(g,r)
	_skyline(g,r,b)
	A.flush(g,r,b)

static func _ground(b:Dictionary)->void:
	for side in [-1.0,1.0]:
		var s:=float(side)
		for rz in [159.,182.]:
			var z:=float(rz)
			A.slab(b,"cement",Vector3(13.9*s,0.035,z),Vector3(16.1,0.07,12.0 if z<170 else 18.9))
			A.slab(b,"curb",Vector3(5.82*s,0.067,z),Vector3(0.32,0.125,11.6 if z<170 else 18.4))
			for j in range(1,6):
				var ang:=float(j)*PI/12.0
				var edge:=166.35 if z<170 else 173.2
				var dir:=1.0 if z<170 else -1.0
				var p:=Vector3(s*(7.1-1.35*cos(ang)),0.068,edge-1.42*dir*sin(ang))
				A.slab(b,"curb",p,Vector3(0.34,0.126,0.52),-s*dir*ang)
		for j in range(1,12):
			var ledge:=Vector3(5.5*s+sin(j*2.1)*0.44,0.071,163.85+cos(j*2.16)*1.7)
			A.slab(b,"gold" if j%4==0 else "leaf1",ledge,Vector3(0.13,0.008,0.065),j*1.4)
	for j in range(11):
		A.slab(b,"white",Vector3(-5.2+j*1.04,0.007,166.45),Vector3(0.63,0.012,1.40))
		A.slab(b,"white",Vector3(-5.2+j*1.04,0.007,172.85),Vector3(0.63,0.012,0.96))
	for i in range(22):
		for j in range(7):
			var tilt:=PI/4.0 if (i+j)%2==0 else -PI/4.0
			var stone:String=["brick_a","brick","brick_b"][posmod(i*7+j*2,3)]
			A.slab(b,stone,Vector3(-5.34+float(i)*0.51,0.006,168.05+j*0.58),Vector3(0.60,0.014,0.28),tilt)
	for j in range(11):
		var z:=154.3+j*3.63
		A.slab(b,"gold",Vector3(0.11,0.008,z),Vector3(0.082,0.012,1.48))
		A.slab(b,"white",Vector3(-4.5,0.01,z),Vector3(0.064,0.012,1.51))

static func _trees(g:Node3D,b:Dictionary)->void:
	for p in [Vector3(7.8,0.07,161.9),Vector3(8.8,0.08,170.0),Vector3(9.4,0.08,177.6),Vector3(-8.9,0.08,178.6)]:
		var v:Vector3=p
		A.cover(g,b,"bark",v+Vector3.UP*1.25,Vector3(0.45,2.5,0.5))
		for i in range(10):
			var offs:=Vector3(sin(1.7*i)*1.45,2.7+0.36*(i%4),cos(1.7*i)*1.54)
			A.slab(b,["leaf1","leaf2","leaf3","gold"][i%4],v+offs,Vector3(2.15,0.48+0.18*(i%2),1.94),float(i)*0.31)
		for i in range(4):
			var tx:=v+Vector3(sin(1.75*i)*0.65,2.01,cos(1.75*i)*0.68)
			A.form(b,"bark",tx,Vector3(0.14,1.37,0.14),Basis.from_euler(Vector3(0.39,i*1.8,-0.46)))
	# Original cross-hatched steel panels, never through the navigable center.
	A.cover(g,b,"cement",Vector3(12.05,0.10,164.3),Vector3(0.30,0.2,13.6))
	for j in range(9):
		var z:=158.2+j*1.53
		A.slab(b,"metal",Vector3(12.04,0.80,z),Vector3(0.085,1.51,0.089))
		if j==8:
			continue
		A.slab(b,"silver",Vector3(12.03,1.53,z+0.76),Vector3(0.05,0.049,1.55))
		for k in range(5):
			for tilt in [-0.63,0.63]:
				A.form(b,"metal",Vector3(12.035,0.89,z+0.22+k*0.27),Vector3(0.023,1.13,0.022),Basis(Vector3.RIGHT,float(tilt)))

static func _traffic(r:Node3D,b:Dictionary)->void:
	A.slab(b,"metal",Vector3(-7.6,2.94,168.7),Vector3(0.23,5.87,0.23))
	A.slab(b,"metal",Vector3(-0.85,5.27,168.7),Vector3(13.70,0.20,0.22))
	A.slab(b,"metal",Vector3(-0.9,4.69,168.7),Vector3(13.60,0.08,0.12))
	A.slab(b,"black",Vector3(0.5,4.97,168.53),Vector3(1.72,0.56,0.28))
	for i in range(3):
		A.slab(b,"light_red" if i==0 else "dark",Vector3(1.01-i*0.50,4.99,168.355),Vector3(0.25,0.22,0.085))
	A.slab(b,"silver",Vector3(-4.88,4.98,168.51),Vector3(3.18,0.60,0.10))
	A.slab(b,"sign",Vector3(-4.88,4.98,168.42),Vector3(3.06,0.51,0.08))
	A.label(r,Vector3(-4.88,4.98,168.346),"NE 2nd St",0.013)
	A.slab(b,"black",Vector3(-7.54,2.24,168.53),Vector3(0.57,0.68,0.27))
	# Original walk icon built from small white voxels.
	for q in [Vector2(0,0.17),Vector2(0,0.08),Vector2(-0.06,0.0),Vector2(0.07,0.05),Vector2(-0.04,-0.1),Vector2(0.05,-0.16)]:
		A.slab(b,"lit",Vector3(-7.54+q.x,2.24+q.y,168.37),Vector3(0.068,0.077,0.021))
	for x in [-7.3,6.58]:
		A.lamp_post(b,x,182.2)
	A.slab(b,"metal",Vector3(-5.8,1.28,176.4),Vector3(0.08,2.56,0.08))
	A.slab(b,"yellow",Vector3(-5.8,2.15,176.38),Vector3(0.82,0.82,0.06))
	A.label(r,Vector3(-5.8,2.23,176.333),"BIKE",0.008)
	A.slab(b,"gold",Vector3(-5.8,1.64,176.38),Vector3(0.91,0.34,0.06))
	A.label(r,Vector3(-5.8,1.65,176.336),"SHARE THE ROAD",0.0041)

static func _vehicles(g:Node3D,r:Node3D,b:Dictionary)->void:
	A.vehicle(g,b,Vector3(8.0,0.08,166.4),"silver",false,true,true)
	A.vehicle(g,b,Vector3(6.75,0.08,171.15),"silver",true,false,true)
	var center:=Vector3(5.934,1.31,171.15)
	A.slab(b,"ivory",center,Vector3(0.057,0.92,1.09))
	A.label(r,center+Vector3(-0.042,0.02,0),"NEIN",0.011,Color("#9a4840"),-PI/2)
	# Compact circular side badge faceted into an approximation.
	for j in range(10):
		var a:float=TAU*float(j)/10.0
		A.slab(b,"red",center+Vector3(-0.040,cos(a)*0.42,sin(a)*0.42),Vector3(0.029,0.078,0.099))
	# An inset driver silhouette through the van's windshield; static scenery.
	A.slab(b,"dark",Vector3(6.4,1.35,169.12),Vector3(0.27,0.42,0.021))
	A.slab(b,"brown",Vector3(6.4,1.64,169.12),Vector3(0.18,0.18,0.025))

static func _middle(g:Node3D,r:Node3D,b:Dictionary)->void:
	A.facade(g,b,Vector2(16.2,177.9),Vector2(8.9,9.0),3,"tan",false)
	A.facade(g,b,Vector2(-14.3,181.1),Vector2(9.2,8.5),3,"ivory",false)
	A.label(r,Vector3(16.1,2.55,173.30),"MORNING MARKET",0.009)
	A.label(r,Vector3(-14.3,2.61,176.72),"RIVERA TRANSIT",0.009)
	# Real walkable shelter, canopy and bench; no phantom full-hull collision.
	for z in [176.7,179.8]:
		for x in [-7.65,-9.14]:
			A.slab(b,"metal",Vector3(x,1.25,z),Vector3(0.09,2.50,0.09))
	A.slab(b,"navy",Vector3(-8.39,2.60,178.25),Vector3(1.73,0.19,3.44))
	A.slab(b,"glass_hi",Vector3(-9.14,1.43,178.25),Vector3(0.054,1.25,2.72))
	A.slab(b,"brown",Vector3(-8.75,0.54,178.25),Vector3(0.62,0.1,2.08))
	A.label(r,Vector3(-8.4,2.49,176.49),"BUS STOP",0.006)
	# A geometric hand-painted mural using only original color blocks.
	var canvas:=Vector3(-13.5,4.2,176.80)
	A.slab(b,"tan",canvas,Vector3(5.0,3.7,0.08))
	for i in range(18):
		var x:float=-15.55+(i%6)*0.84
		var y:float=3.04+(i/6)*1.12
		A.form(b,["blue","red","leaf2","gold","aqua","brown"][[0,1,4,3,2,0,3,0,4,1,2,4,1,3,0,4,2,1][i]],Vector3(x,y,176.745),Vector3(0.72,0.59,0.038),Basis(Vector3.BACK,(i%3-1)*PI/4))

static func _skyline(g:Node3D,r:Node3D,b:Dictionary)->void:
	for i in range(6):
		# Keep the backdrop outside the playable quay and pharmacy.
		var x:float=-37.0-i*5.5
		var z:float=208.0+(i%3)*9.0
		var h:float=12.0+((i*3)%7)*2.0
		var w:=3.2+float(i%3)*0.72
		A.slab(b,"sky_3" if i%2==0 else "sky_2",Vector3(x,h*0.5,z),Vector3(w,h,4.7))
		for j in range(11):
			var y:float=1.25+j*h/12.0
			A.slab(b,"glass_hi" if i%2==0 else "ivory",Vector3(x,y,z-2.395),Vector3(w-0.30,0.36,0.055))
			for k in range(3):
				A.slab(b,"sky_1",Vector3(x-w*0.24+k*w*0.24,y,z-2.43),Vector3(0.055,0.47,0.022))
		A.slab(b,"silver",Vector3(x,h+0.12,z),Vector3(w,0.24,4.75))

# Dress a single existing storefront bay, not a new shop or route. The existing
# wall is the only collider; all pieces are static visual attachments.
static func _rivera_route_desk(g:Node3D,root:Node3D)->void:
	var desk:=Node3D.new()
	desk.name="RiveraRouteDesk"
	root.add_child(desk)
	var b:Dictionary={}
	const BAY_Z:=182.11
	# A muted teal awning cap fills only the existing canopy footprint. It
	# remains a distinct landmark from above without a floating marker.
	A.slab(b,"sign",Vector3(-9.11,2.22,BAY_Z),Vector3(.98,.028,1.50))
	for x:float in [-9.51,-8.73]:
		A.slab(b,"gold",Vector3(x,2.238,BAY_Z),Vector3(.041,.010,1.46))
	for z:float in [BAY_Z-.68,BAY_Z+.68]:
		A.slab(b,"ivory",Vector3(-9.10,2.239,z),Vector3(.76,.011,.033))
	var crest:=Label3D.new()
	crest.name="CanopyRoute"
	crest.text="R4"
	crest.position=Vector3(-9.10,2.247,BAY_Z)
	crest.rotation.x=-PI*0.5
	crest.font_size=42
	crest.pixel_size=0.013
	crest.modulate=Color("#fff1c9")
	crest.outline_size=2
	desk.add_child(crest)
	# Compact painted header flush with the shutter surround and below
	# the original awning. No extended sign or protruding cover.
	A.slab(b,"metal",Vector3(-9.448,1.80,BAY_Z),Vector3(.075,.25,1.46))
	A.slab(b,"sign",Vector3(-9.402,1.80,BAY_Z),Vector3(.019,.21,1.40))
	A.slab(b,"gold",Vector3(-9.389,1.705,BAY_Z),Vector3(.010,.018,1.35))
	A.label(desk,Vector3(-9.387,1.805,BAY_Z),"R4  ROUTE",.0060,Color("#fff1c9"),PI*.5)
	desk.get_child(-1).name="RouteDeskFascia"
	# Roll-down shutter and a small, originally drawn route board show this
	# transit counter is closed and the line continues north to Riverfront.
	A.slab(b,"metal",Vector3(-9.485,.92,BAY_Z+.31),Vector3(.058,1.52,.78))
	A.slab(b,"navy",Vector3(-9.447,.90,BAY_Z+.31),Vector3(.030,1.38,.71))
	for i:int in range(12):
		var tint:String="silver" if i%4==0 else "glass"
		A.slab(b,tint,Vector3(-9.426,.251+i*.115,BAY_Z+.31),Vector3(.012,.029,.69))
	A.slab(b,"rust",Vector3(-9.406,.434,BAY_Z+.31),Vector3(.018,.120,.144))
	A.slab(b,"black",Vector3(-9.397,.453,BAY_Z+.31),Vector3(.012,.042,.043))
	A.slab(b,"sign",Vector3(-9.480,1.09,BAY_Z-.43),Vector3(.060,1.11,.56))
	A.slab(b,"ivory",Vector3(-9.437,1.09,BAY_Z-.43),Vector3(.022,1.02,.49))
	A.label(desk,Vector3(-9.421,1.50,BAY_Z-.43),"RIVERFRONT",.0030,Color("#275044"),PI*.5)
	desk.get_child(-1).name="RiverfrontTimetable"
	A.slab(b,"sign",Vector3(-9.419,1.04,BAY_Z-.49),Vector3(.011,.57,.024))
	for i:int in range(4):
		A.slab(b,"sign",Vector3(-9.417,.79+i*.16,BAY_Z-.49),Vector3(.011,.058,.072))
		A.slab(b,"shadow",Vector3(-9.416,.788+i*.16,BAY_Z-.375),Vector3(.012,.022,.107+float(i%2)*.034))
	A.slab(b,"gold",Vector3(-9.420,.682,BAY_Z-.43),Vector3(.011,.035,.403))
	A.label(desk,Vector3(-9.418,.633,BAY_Z-.43),"WALK TO QUAY",.0027,Color("#3c5047"),PI*.5)
	# Existing curb/traffic, market and Riverfront signs stay untouched.
	A.flush(g,desk,b)
