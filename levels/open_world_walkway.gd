extends RefCounted
## East service loop: daylight pedestrian causeway with two open ends.
## Shared ordinary District 1 geometry; never changes checkpoints or campaign gates.
const A:=preload("res://levels/day_arcadia.gd")
const EAST:=33.0
const SOUTH:=73.0
const NORTH:=153.0
const INNER:=22.0
const SOUTH_CONNECT:=77.0
const NORTH_CONNECT:=150.6

static func accepts(p:Vector3)->bool:
	return p.x<=INNER or (p.z>=SOUTH+0.28 and p.z<=NORTH-0.28 and p.x<=EAST-0.28)

static func build(g:Node3D)->void:
	var r:=Node3D.new()
	r.name="EastServiceLoop"
	g.add_child(r)
	var b:Dictionary={}
	_landscape(g,r,b)
	# The walkway meets the existing floors at x22; all paving is traversable.
	A.slab(b,"road",Vector3(27.49,-0.078,113),Vector3(11.1,0.14,80.0))
	A.slab(b,"brick",Vector3(26.8,-0.009,113),Vector3(4.5,0.018,79.1))
	for z:float in [SOUTH_CONNECT,NORTH_CONNECT]:
		A.slab(b,"brick_b",Vector3(15.45,-0.008,z),Vector3(20.2,0.018,2.85))
		A.slab(b,"white",Vector3(18.1,0.014,z-1.26),Vector3(13.55,.013,.055))
		A.slab(b,"white",Vector3(18.1,0.014,z+1.26),Vector3(13.55,.013,.055))
	# Solid fence rails correspond to actual collision; both painted openings are real.
	_fence(g,b,22.06,79.45,148.0)
	_fence(g,b,32.86,73.0,153.0)
	for z:float in [73.2,152.9]:
		A.cover(g,b,"metal",Vector3(27.5,.78,z),Vector3(10.96,1.56,.19))
		A.slab(b,"curb",Vector3(27.5,.10,z),Vector3(10.96,.24,.32))
	for i in range(32):
		var z:=74.3+i*2.48
		A.slab(b,"cement",Vector3(24.55,.018,z),Vector3(.13,.03,2.4))
		A.slab(b,"cement",Vector3(29.05,.018,z),Vector3(.13,.03,2.4))
		A.slab(b,"brick_a",Vector3(26.8,.012,z),Vector3(4.5,.01,.038))
		if i%4==2:
			A.slab(b,"gold",Vector3(26.8,.018,z),Vector3(.17,.025,.94))
		if i%6==4:
			A.slab(b,"drain",Vector3(29.23,.018,z),Vector3(.23,.03,1.22))
			for j in range(5):
				A.slab(b,"silver",Vector3(29.23,.034,z-.46+j*.23),Vector3(.20,.008,.04))
	# Tree planters, benches and utility island on edges, leaving center open.
	for pos:Vector2 in [Vector2(31.06,84),Vector2(31.06,99),Vector2(31.06,114),Vector2(31.06,130),Vector2(31.06,142)]:
		A.cover(g,b,"sand",Vector3(pos.x,.31,pos.y),Vector3(2.02,.62,2.35))
		A.slab(b,"stain",Vector3(pos.x,.635,pos.y),Vector3(1.69,.06,2.0))
		A.slab(b,"bark",Vector3(pos.x,1.72,pos.y),Vector3(.24,2.25,.34))
		for k in range(7):
			A.slab(b,["leaf1","leaf2","leaf3"][k%3],Vector3(pos.x+sin(k*1.9)*.77,2.9+k*.20,pos.y+cos(k*1.9)*.75),Vector3(1.37,.56,1.48),k*.33)
		A.cover(g,b,"brown",Vector3(30.14,.49,pos.y+2.52),Vector3(.44,.99,1.92))
		A.slab(b,"tan",Vector3(29.95,.48,pos.y+2.52),Vector3(.68,.105,1.92))
		for k in [-1.,1.]:
			A.slab(b,"black",Vector3(30.06,.26,pos.y+.63*k+2.52),Vector3(.27,.54,.10))
	for z:float in [89.0,106.5,122.0,137.0]:
		A.lamp_post(b,24.04,z)
		A.cover(g,b,"metal",Vector3(24.04,.54,z),Vector3(.19,1.08,.19))
	for i in range(9):
		A.slab(b,["gold","blue","rust"][i%3],Vector3(32.51,1.12,107.6+i*.69),Vector3(.05,.67,.66))
	A.cover(g,b,"navy",Vector3(30.48,.65,120.55),Vector3(.93,1.30,1.52))
	A.slab(b,"glass_hi",Vector3(29.994,.79,120.55),Vector3(.048,.33,1.14))
	A.slab(b,"gold",Vector3(29.98,.66,120.02),Vector3(.033,.43,.034))
	_sign(r,b,Vector3(4.75,1.61,SOUTH_CONNECT-.7),"EAST WALK  >\nDOWNTOWN",PI)
	_sign(r,b,Vector3(4.75,1.61,NORTH_CONNECT+.82),"EAST WALK  <\nSUNLINE FUEL",0.0)
	_sign(r,b,Vector3(27.35,1.61,78.4),"EAST SERVICE WALK\nSUNLINE / DOWNTOWN",0.0)
	_sign(r,b,Vector3(27.35,1.61,149.2),"EAST SERVICE WALK\nDOWNTOWN / SUNLINE",PI)
	_sign(r,b,Vector3(23.24,1.61,115.3),"STORMWATER SERVICE\nEAST WALK",PI/2.0)
	A.flush(g,r,b)

static func _landscape(_g:Node3D,r:Node3D,b:Dictionary)->void:
	# Beyond the fence is an ornamental drainage reserve, not playable space.
	# Continue the earth under both path caps so cenital view never exposes sky there.
	A.slab(b,"leaf1",Vector3(39.1,-.22,113.45),Vector3(34.0,.23,111.1))
	A.slab(b,"dark",Vector3(27.46,-.125,69.4),Vector3(11.0,.18,7.6))
	A.slab(b,"dark",Vector3(27.46,-.125,156.7),Vector3(11.0,.18,7.6))
	A.slab(b,"asphalt_edge",Vector3(36.6,-.115,113.5),Vector3(6.6,.16,104.0))
	A.slab(b,"navy",Vector3(37.42,-.023,113.5),Vector3(4.50,.023,103.9))
	for i in range(26):
		var z:=63.9+i*3.88
		A.slab(b,"leaf2",Vector3(33.77,.14,z),Vector3(1.27,.38,2.23+(i%3)*.26),i*.44)
		A.slab(b,"cement",Vector3(40.66,-.009,z),Vector3(1.02,.04,3.52))
		for j in range(2):
			A.slab(b,"blue",Vector3(36.16+(.55+j*.85)*sin(i*2.7+j*.7)+j*1.82,.011,z+cos(i*1.8+j*.85)*1.02),Vector3(1.19,.008,.048))
		if i%3==0:
			var tx:=43.2+sin(i*3.3)*2.1
			A.slab(b,"bark",Vector3(tx,1.43,z),Vector3(.31,2.86,.34))
			for j in range(5):
				A.slab(b,["leaf1","leaf2","leaf3"][j%3],Vector3(tx+sin(j*1.6)*1.0,2.6+j*.25,z+cos(j*1.6)*.86),Vector3(1.89,.71,1.70),j*.41)
	for z:float in [76.,150.9]:
		var stencil:=Label3D.new()
		stencil.text="EAST WALK"
		stencil.font_size=60
		stencil.pixel_size=.007
		stencil.modulate=Color("#e5dac4")
		stencil.outline_size=0
		stencil.rotation.x=-PI*.5
		stencil.position=Vector3(26.68,.021,z)
		r.add_child(stencil)

static func _fence(g:Node3D,b:Dictionary,x:float,z0:float,z1:float)->void:
	A.cover(g,b,"metal",Vector3(x,.78,(z0+z1)*.5),Vector3(.14,1.56,z1-z0))
	A.slab(b,"curb",Vector3(x,.11,(z0+z1)*.5),Vector3(.49,.26,z1-z0))
	for i in range(int((z1-z0)/1.9)+1):
		var z:=minf(z0+i*1.9,z1)
		A.slab(b,"silver",Vector3(x,.97,z),Vector3(.085,1.9,.084))

static func _sign(r:Node3D,b:Dictionary,p:Vector3,words:String,yaw:float)->void:
	var basis:=Basis(Vector3.UP,yaw)
	A.slab(b,"black",p+Vector3.DOWN*.76,Vector3(.10,1.73,.096))
	A.slab(b,"sign",p,Vector3(2.22,.82,.10),yaw)
	var label:=Label3D.new()
	label.font_size=48
	label.double_sided=false
	label.pixel_size=.0078
	label.text=words
	label.modulate=Color("#fff4d4")
	label.rotation.y=yaw
	label.position=p+basis.z*.063
	r.add_child(label)
