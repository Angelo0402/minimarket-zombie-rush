extends RefCounted
## Original Arcadia crossroads. Local colour-batched geometry; no external files.
const C={
	"road":"#686f75", "patch":"#5f666b", "road_old":"#767a7c","crack":"#42494c","asphalt_edge":"#555a60",
	"brick":"#946b59","brick_a":"#845e50","brick_b":"#a37f64","cement":"#b0a99c","curb":"#d0c7b9", "drain":"#474b50","yellow":"#f4bd42",
	"white":"#eee9d7","ivory":"#ded4b5","shadow":"#4a453e","sand":"#b7a58d","tan":"#967765","stain":"#756455","dark":"#5b4b48",
	"brown":"#705449","rust":"#965b4c","blue":"#4b718d","navy":"#345268","aqua":"#7195a4","glass":"#516674","glass_hi":"#8ca6aa",
	"sky_1":"#8b9fa8","sky_2":"#aebbbd","sky_3":"#6e8798","metal":"#454b51","silver":"#a4afb2","black":"#2a2c32",
	"sign":"#275e50","red":"#bd3e3b","light_red":"#ff362c","gold":"#be8736","leaf1":"#495838","leaf2":"#667447","leaf3":"#839154",
	"bark":"#645648","bark_light":"#8d7b5d","trunk":"#89806c","bus_blue":"#354d68","rear":"#9e433b","lit":"#ebe1a2","cones":"#ed6d31"
}

static func slab(b:Dictionary,k:String,p:Vector3,s:Vector3, yaw:=0.0)->void:
	if not b.has(k):
		b[k]=[]
	b[k].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(s),p))

static func form(b:Dictionary,k:String,p:Vector3,s:Vector3, basis:Basis)->void:
	if not b.has(k):
		b[k]=[]
	b[k].append(Transform3D(basis.scaled_local(s),p))

static func cover(g:Node3D,b:Dictionary,k:String,p:Vector3,s:Vector3)->void:
	slab(b,k,p,s)
	g.map_boxes.append(AABB(p-s*0.5,s))

static func flush(g:Node3D,root:Node3D,b:Dictionary)->void:
	var cube:=BoxMesh.new()
	for k in b:
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=cube
		m.instance_count=b[k].size()
		for i in m.instance_count:
			m.set_instance_transform(i,b[k][i])
		var n:=MultiMeshInstance3D.new()
		n.name="Arc_"+k
		n.multimesh=m
		var metallic:=0.22 if k in ["bus_blue","silver","glass_hi"] else 0.0
		var rough:=0.35 if k in ["glass","glass_hi","bus_blue","silver","white"] else 0.89
		var glow:=0.86 if k=="light_red" else 0.13 if k=="lit" else 0.0
		n.material_override=g.mat(Color(C[k]),rough,glow,metallic)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k in ["sand","ivory","tan","dark","brown","navy","leaf1","leaf2","bark","white","bus_blue","metal"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)

static func label(root:Node3D,at:Vector3,words:String,size:float,color:=Color("#f8eee0"),yaw:=PI)->void:
	var l:=Label3D.new()
	l.text=words
	l.font_size=42
	l.pixel_size=size
	l.modulate=color
	l.outline_size=3
	l.outline_modulate=Color(0.07,0.09,0.11,0.8)
	l.rotation.y=yaw
	l.position=at
	root.add_child(l)

static func surfaces(b:Dictionary)->void:
	slab(b,"road",Vector3(0,-0.065,129),Vector3(44,0.13,48))
	for row in [109.,137.]:
		for side in [-1.0,1.0]:
			var s:=float(side)
			var center:float=float(row)+7.70
			slab(b,"cement",Vector3(s*9.2,0.018,center),Vector3(7.5,0.036,15.4))
			slab(b,"curb",Vector3(s*5.48,0.038,center),Vector3(0.24,0.074,15.4))
			# Recessed little brick retail yards, each divided into lower contrast rows.
			for r in range(10):
				var z:float=center-7.36+1.53*r
				slab(b,"shadow",Vector3(s*9.2,0.039,z),Vector3(7.43,0.006,0.025))
				for j in range(4):
					var x:=s*(6.2+1.60*j)
					var k: String=["brick_a","brick_b","brick"][posmod(r*5+j*2,3)]
					slab(b,k,Vector3(x,0.041,z+0.66),Vector3(1.51,0.006,1.26))
	for x in [-14.5,14.5]:
		for z in [120.63,132.24]:
			slab(b,"curb",Vector3(x,0.024,z),Vector3(14.9,0.048,0.27))
			slab(b,"cement",Vector3(x,0.025,z+(-0.72 if z<125 else 0.72)),Vector3(14.9,0.05,1.45))
	for x in [-5.30,5.30]:
		for j in range(10):
			slab(b,"white",Vector3(x,0.010,121.78+j*1.11),Vector3(1.52,0.013,0.59))
	for z in [122.35,130.30]:
		for j in range(9):
			slab(b,"white",Vector3(-4.58+j*1.15,0.010,z),Vector3(0.65,0.012,1.38))
	for side in [-1.0,1.0]:
		for i in range(5):
			var z:float=107.0+i*2.66 if side<0 else 134.5+i*3.14
			slab(b,"road_old",Vector3(0,0.010,z),Vector3(0.095,0.01,1.57))
			slab(b,"yellow",Vector3(side*0.16,0.01,z),Vector3(0.065,0.012,0.81))
		var stop:float=119.4 if side<0 else 132.57
		slab(b,"white",Vector3(side*2.73,0.009,stop),Vector3(5.28,0.01,0.12))
	# Original stamped brick threshold and varied worn asphalt filler.
	for j in range(8):
		for i in range(14):
			var x:float=-4.95+0.74*i+0.24*(j%2)
			slab(b,"brick_a" if (i+j)%3==0 else "brick_b" if (i+2*j)%7==0 else "brick",Vector3(x,0.005,119.86+0.25*j),Vector3(0.70,0.009,0.216))
	for i in range(49):
		var x:float=-21.2+fposmod(1.675*i*i+0.68*i,42.4)
		var z:float=106.3+fposmod(i*3.47+i*i*0.09,45.2)
		var in_street:bool=absf(x)<5.1 or (z>121.2 and z<131.7)
		if not in_street:
			continue
		var yaw:=float(i%9)*0.31
		slab(b,"patch",Vector3(x,0.003,z),Vector3(0.73+0.19*(i%4),0.005,0.61+0.23*(i%3)),yaw)
		slab(b,"crack",Vector3(x,0.007,z+0.075),Vector3(0.46+0.14*(i%4),0.005,0.035+0.009*(i%2)),yaw)
		slab(b,"crack",Vector3(x+0.18,0.007,z+0.15),Vector3(0.37,0.005,0.027),-0.6+yaw)
	for x in [-5.68,5.68]:
		for z in [119.95,133.45]:
			slab(b,"drain",Vector3(x,0.055,z),Vector3(0.62,0.015,0.41))
			for i in range(5):
				slab(b,"silver",Vector3(x-0.233+0.112*i,0.065,z),Vector3(0.035,0.01,0.36))
			for i in range(11):
				slab(b,"leaf2" if i%3==0 else "gold",Vector3(x+0.15+sin(i*3.4)*0.58,0.068,z+cos(i*1.6)*0.77),Vector3(0.047+(i%3)*0.022,0.008,0.09),i*1.5)

static func facade(g:Node3D,b:Dictionary,p:Vector2,size:Vector2,levels:int,k:String,balcony:bool)->void:
	var h:=2.1+levels*1.36
	var x:=p.x
	var z:=p.y
	var wx:=size.x
	var wz:=size.y
	var s:float=1.0 if x>0 else -1.0
	cover(g,b,k,Vector3(x,h*0.5,z),Vector3(wx,h,wz))
	slab(b,"shadow",Vector3(x,1.10,z-wz*0.5-0.011),Vector3(wx,2.15,0.04))
	slab(b,"stain",Vector3(x,h+0.05,z),Vector3(wx+0.35,0.13,wz+0.37))
	var face:=x-s*(wx*0.5+0.029)
	var front:=z-wz*0.5-0.034
	for f in range(levels):
		var y:=2.55+f*1.36
		slab(b,"stain" if f%3==1 else "curb",Vector3(x,y-0.41,front),Vector3(wx,0.084,0.056))
		slab(b,"stain",Vector3(face,y-0.38,z),Vector3(0.054,0.076,wz))
		for i in range(4):
			var xx:=x-wx*0.347+i*wx*0.232
			slab(b,"silver",Vector3(xx,y,front-0.037),Vector3(wx*0.138,0.82,0.047))
			slab(b,"glass",Vector3(xx,y,front-0.066),Vector3(wx*0.122,0.72,0.02))
			slab(b,"glass_hi" if (i+f)%3==0 else "navy",Vector3(xx,y+0.162,front-0.084),Vector3(wx*0.116,0.28,0.018))
			slab(b,"silver",Vector3(xx,y,front-0.099),Vector3(0.045,0.72,0.018))
			if balcony and (i+f)%4!=0:
				slab(b,"curb",Vector3(xx,y-0.43,front-0.40),Vector3(wx*0.203,0.16,0.81))
				slab(b,"glass_hi",Vector3(xx,y-0.14,front-0.75),Vector3(wx*0.193,0.42,0.043))
				slab(b,"silver",Vector3(xx,y+0.085,front-0.76),Vector3(wx*0.196,0.04,0.070))
				for bx in [-1,1]:
					slab(b,"metal",Vector3(xx+bx*wx*0.09,y-0.14,front-0.78),Vector3(0.045,0.47,0.040))
		for i in range(5):
			var zz:=z-wz*0.366+i*wz*0.181
			slab(b,"silver",Vector3(face-s*0.035,y,zz),Vector3(0.045,0.79,wz*0.13))
			slab(b,"glass",Vector3(face-s*0.067,y,zz),Vector3(0.039,0.70,wz*0.114))
			slab(b,"glass_hi" if (f+i)%2==0 else "navy",Vector3(face-s*0.086,y+0.17,zz),Vector3(0.025,0.29,wz*0.106))
			if balcony and i%2==f%2:
				slab(b,"curb",Vector3(face-s*0.36,y-0.43,zz),Vector3(0.75,0.17,wz*0.156))
				slab(b,"glass_hi",Vector3(face-s*0.712,y-0.144,zz),Vector3(0.047,0.46,wz*0.155))
				slab(b,"silver",Vector3(face-s*0.728,y+0.098,zz),Vector3(0.066,0.049,wz*0.156))
	for i in range(4):
		var zz:=z-wz*0.355+i*wz*0.237
		slab(b,"navy",Vector3(face-s*0.072,1.08,zz),Vector3(0.14,1.94,wz*0.166))
		slab(b,"glass_hi",Vector3(face-s*0.154,1.26,zz),Vector3(0.032,1.23,wz*0.150))
		slab(b,"silver",Vector3(face-s*0.175,1.13,zz),Vector3(0.053,1.84,0.046))
		form(b,"blue",Vector3(face-s*0.54,2.09,zz),Vector3(1.12,0.115,wz*0.18),Basis(Vector3.BACK,-s*0.18))
		slab(b,"navy",Vector3(face-s*1.08,1.94,zz),Vector3(0.11,0.13,wz*0.184))
	for i in range(3):
		var xx:=x-wx*0.31+i*wx*0.31
		slab(b,"glass",Vector3(xx,1.05,front-0.055),Vector3(wx*0.247,1.87,0.06))
		slab(b,"silver",Vector3(xx,1.04,front-0.110),Vector3(0.049,1.84,0.048))
		form(b,"blue",Vector3(xx,2.09,front-0.40),Vector3(wx*0.264,0.12,0.91),Basis(Vector3.RIGHT,0.19))

static func tree(b:Dictionary,p:Vector3,palm:bool,h:float)->void:
	var stem:float=0.18 if palm else 0.39
	slab(b,"bark",p+Vector3(0,h*0.5,0),Vector3(stem,h,stem))
	for y in range(7):
		slab(b,"bark_light",p+Vector3(0,0.22+y*h/8.0,0),Vector3(stem+0.075,0.05,stem+0.075),y*0.3)
	for i in range(10 if palm else 19):
		var a:=i*2.399963
		var f:=Vector3(cos(a),0,sin(a))
		if palm:
			var reach:float=1.6+0.16*(i%4)
			form(b,["leaf1","leaf2","leaf3"][i%3],p+f*reach*0.39+Vector3.UP*(h+0.04),Vector3(reach,0.13,0.34),Basis(Vector3.UP,-a)*Basis(Vector3.BACK,-0.11+float(i%3)*0.12))
			form(b,"leaf2",p+f*reach*0.85+Vector3.UP*(h-0.23),Vector3(reach*0.53,0.10,0.19),Basis(Vector3.UP,-a)*Basis(Vector3.BACK,-0.4))
		else:
			var reach:float=0.45+0.33*(i%6)
			var y:=h+0.7+sin(i*2.3)*0.68
			slab(b,["leaf1","leaf2","leaf3"][i%3],p+f*reach+Vector3.UP*y,Vector3(1.25+0.17*(i%4),0.78+0.22*(i%3),1.44+0.20*(i%4)),a)

static func cone(b:Dictionary,p:Vector3)->void:
	slab(b,"black",p+Vector3.UP*0.033,Vector3(0.30,0.066,0.30))
	for i in range(5):
		var w:=0.22-i*0.035
		slab(b,"white" if i==2 else "cones",p+Vector3.UP*(0.09+i*0.085),Vector3(w,0.089,w))

static func vehicle(g:Node3D,b:Dictionary,at:Vector3,k:String,truck:bool,across:bool,solid:bool)->void:
	var length:=4.6 if truck else 2.72
	var width:=1.55 if truck else 1.26
	var ht:=1.78 if truck else 0.87
	var rot:=PI/2.0 if across else 0.0
	var basis:=Basis(Vector3.UP,rot)
	if solid:
		var dim:=Vector3(length,ht,width) if across else Vector3(width,ht,length)
		g.map_boxes.append(AABB(at+Vector3.UP*ht*0.5-dim*0.5,dim))
	slab(b,"black",at+Vector3.UP*0.27,Vector3(width*0.94,0.24,length*0.94),rot)
	slab(b,k,at+Vector3.UP*0.49,Vector3(width,0.39,length),rot)
	if truck:
		slab(b,"white",at+basis*Vector3(0,1.10,0.47),Vector3(width,1.34,length*0.68),rot)
		slab(b,"silver",at+basis*Vector3(0,1.09,length*0.50+0.025),Vector3(width*0.90,1.24,0.046),rot)
		slab(b,"metal",at+basis*Vector3(0,1.08,length*0.50+0.062),Vector3(0.035,1.21,0.025),rot)
		slab(b,"white",at+basis*Vector3(0,0.89,-length*0.34),Vector3(width,0.65,1.36),rot)
		slab(b,"glass",at+basis*Vector3(0,0.993,-length*0.485),Vector3(width*0.8,0.42,0.049),rot)
	else:
		slab(b,"glass",at+basis*Vector3(0,0.80,0.04),Vector3(width*0.78,0.36,length*0.55),rot)
		form(b,"glass_hi",at+basis*Vector3(0,0.761,-length*0.244),Vector3(width*0.72,0.28,0.07),basis*Basis(Vector3.RIGHT,0.39))
		slab(b,k,at+basis*Vector3(0,0.987,0.09),Vector3(width*0.785,0.105,length*0.39),rot)
		slab(b,"metal",at+basis*Vector3(0,0.435,-length*0.501),Vector3(width*0.48,0.10,0.025),rot)
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			var c:Vector3=at+basis*Vector3(sx*width*0.435,0.23,sz*length*0.31)
			slab(b,"black",c,Vector3(0.22,0.43,0.49),rot)
			slab(b,"silver",c+basis*Vector3(sx*0.126,0.0,0),Vector3(0.032,0.26,0.32),rot)
			slab(b,"black",c+basis*Vector3(sx*0.15,0.0,0),Vector3(0.03,0.061,0.07),rot)
		for sz in [-1.0,1.0]:
			slab(b,"lit" if sz<0 else "rear",at+basis*Vector3(sx*width*0.34,0.54,sz*length*0.507),Vector3(0.27,0.11,0.03),rot)

static func beam(b:Dictionary,a:Vector3,c:Vector3,k:String,thick:float)->void:
	var d:=c-a
	var t:=Basis.looking_at(d.normalized(),Vector3.UP if absf(d.normalized().dot(Vector3.UP))<0.9 else Vector3.RIGHT)
	form(b,k,(a+c)*0.5,Vector3(thick,thick,d.length()),t)

static func cross_sign(root:Node3D,b:Dictionary,x:float,z:float)->void:
	slab(b,"metal",Vector3(x,0.89,z),Vector3(0.065,1.78,0.065))
	form(b,"black",Vector3(x,1.88,z),Vector3(0.54,0.54,0.055),Basis(Vector3.BACK,PI/4))
	form(b,"yellow",Vector3(x,1.88,z-0.05),Vector3(0.47,0.47,0.047),Basis(Vector3.BACK,PI/4))
	slab(b,"yellow",Vector3(x,1.36,z-0.05),Vector3(0.40,0.184,0.05))
	label(root,Vector3(x,1.373,z-0.085),"←",0.0045,Color("#2b2d31"))
	slab(b,"black",Vector3(x,2.0,z-0.082),Vector3(0.066,0.070,0.014))
	form(b,"black",Vector3(x,1.895,z-0.084),Vector3(0.054,0.14,0.015),Basis(Vector3.BACK,0.35))
	form(b,"black",Vector3(x+0.04,1.808,z-0.083),Vector3(0.05,0.153,0.015),Basis(Vector3.BACK,0.51))
	form(b,"black",Vector3(x-0.057,1.813,z-0.083),Vector3(0.045,0.153,0.015),Basis(Vector3.BACK,-0.54))
	form(b,"black",Vector3(x-0.036,1.916,z-0.083),Vector3(0.037,0.113,0.015),Basis(Vector3.BACK,-0.63))

static func signals(root:Node3D,b:Dictionary,z:float,near:bool)->void:
	var pole:=6.33 if near else -6.29
	slab(b,"black",Vector3(pole,0.09,z),Vector3(0.64,0.18,0.53))
	slab(b,"metal",Vector3(pole,2.24,z),Vector3(0.22,4.48,0.21))
	slab(b,"metal",Vector3(0.0,4.33,z),Vector3(12.64,0.19,0.21))
	if near:
		beam(b,Vector3(pole,4.64,z),Vector3(2.4,4.33,z),"metal",0.06)
	for x in [-2.65,2.15]:
		slab(b,"black",Vector3(x,4.11,z-0.04),Vector3(1.13,0.40,0.22))
		for i in range(3):
			var xx:float=x-0.34+0.34*i
			slab(b,"metal",Vector3(xx,4.12,z-0.175),Vector3(0.27,0.27,0.054))
			slab(b,"light_red" if i==0 else "black",Vector3(xx,4.108,z-0.211),Vector3(0.15,0.164,0.02))
			slab(b,"black",Vector3(xx,4.247,z-0.231),Vector3(0.24,0.06,0.12))
	var sign_x:=3.97 if near else -4.44
	var dim:=2.25 if near else 3.28
	slab(b,"white",Vector3(sign_x,4.27,z-0.136),Vector3(dim,0.53,0.08))
	slab(b,"sign",Vector3(sign_x,4.27,z-0.187),Vector3(dim-0.12,0.435,0.04))
	label(root,Vector3(sign_x,4.27,z-0.222),"NE 2nd St" if near else "North Vice Ave",0.0087 if near else 0.0093)

static func lamp_post(b:Dictionary,x:float,z:float)->void:
	var dir:=-signf(x)
	slab(b,"metal",Vector3(x,1.72,z),Vector3(0.13,3.44,0.15))
	slab(b,"black",Vector3(x,0.13,z),Vector3(0.25,0.26,0.28))
	slab(b,"metal",Vector3(x+dir*0.41,3.34,z),Vector3(0.84,0.106,0.108))
	slab(b,"silver",Vector3(x+dir*0.88,3.31,z),Vector3(0.38,0.13,0.25))
	slab(b,"lit",Vector3(x+dir*0.88,3.239,z),Vector3(0.31,0.043,0.212))

static func sidewalk_figures(b:Dictionary,p:Vector3,top:String)->void:
	for i in [-1.0,1.0]:
		slab(b,"black",p+Vector3(i*0.092,0.26,0),Vector3(0.15,0.52,0.15))
		slab(b,top,p+Vector3(i*0.25,0.72,0),Vector3(0.10,0.48,0.145))
	slab(b,top,p+Vector3.UP*0.74,Vector3(0.39,0.49,0.24))
	slab(b,"sand",p+Vector3.UP*1.15,Vector3(0.23,0.30,0.22))
	slab(b,"shadow",p+Vector3.UP*1.315,Vector3(0.24,0.066,0.23))

static func build(g:Node3D)->void:
	var root:=Node3D.new()
	root.name="ArcadiaIntersection"
	g.add_child(root)
	var b:Dictionary={}
	surfaces(b)
	facade(g,b,Vector2(13.37,141.0),Vector2(9.75,12.0),7,"sand",true)
	facade(g,b,Vector2(21.1,140.7),Vector2(5.4,12.1),6,"dark",true)
	facade(g,b,Vector2(14.4,114.0),Vector2(9.0,8.0),5,"brown",false)
	facade(g,b,Vector2(-14.1,143.0),Vector2(9.2,13.8),6,"ivory",true)
	facade(g,b,Vector2(-17.9,115.1),Vector2(6.2,8.3),5,"tan",false)
	facade(g,b,Vector2(-22.0,139.0),Vector2(5.0,9.8),7,"aqua",false)
	slab(b,"sand",Vector3(12.28,2.95,134.92),Vector3(6.55,0.76,0.15))
	label(root,Vector3(12.28,2.99,134.819),"ARCADIA",0.019)
	label(root,Vector3(8.37,2.91,139.34),"ARCADIA TOWERS",0.010,Color("#eee4cb"),-PI/2)
	label(root,Vector3(-11.56,2.87,135.91),"BAYLINE MARKET",0.012)
	label(root,Vector3(11.2,2.84,109.90),"LIMON BOOKS",0.013)
	for i in range(9):
		var sgn:float=-1.0 if i%2==0 else 1.0
		var xx:=sgn*(5.4+float(i%5)*4.9)
		# Former distant proxies are now outside the reachable Riverfront pocket.
		var zz:=254.5+float(i%4)*7.8
		var hh:=10.1+float((i*7)%8)*2.2
		var col:String=["sky_1","sky_2","sky_3"][i%3]
		slab(b,col,Vector3(xx,hh*0.5,zz),Vector3(4.0+float(i%3),hh,6.1))
		for r in range(7):
			slab(b,col if r%2==0 else "aqua",Vector3(xx,1.7+r*hh/8.0,zz-3.067),Vector3(3.75+float(i%3),0.44,0.054))
	# Pedestrian bridge and supports, anchored above the open corridor.
	slab(b,"cement",Vector3(0,4.82,149.45),Vector3(17.8,0.41,1.68))
	slab(b,"glass_hi",Vector3(0,5.33,148.69),Vector3(17.8,0.69,0.091))
	slab(b,"silver",Vector3(0,5.73,148.68),Vector3(17.8,0.095,0.11))
	for j in range(12):
		slab(b,"metal",Vector3(-8.7+j*1.57,5.30,148.61),Vector3(0.096,0.89,0.12))
	for x in [-8.4,8.4]:
		slab(b,"cement",Vector3(x,2.42,149.45),Vector3(0.63,4.84,1.07))
	signals(root,b,126.0,true)
	signals(root,b,133.92,false)
	cross_sign(root,b,7.04,120.05)
	cross_sign(root,b,-6.94,131.99)
	for x in [-6.1,6.2]:
		for z in [111.3,138.65,147.9]:
			lamp_post(b,x,z)
	tree(b,Vector3(8.1,0.05,132.9),true,4.9)
	tree(b,Vector3(8.0,0.05,146.6),true,4.25)
	tree(b,Vector3(8.2,0.05,114.4),true,3.85)
	tree(b,Vector3(-7.6,0.05,122.19),false,3.95)
	tree(b,Vector3(-8.1,0.05,136.6),false,4.7)
	tree(b,Vector3(-10.55,0.07,131.1),false,4.0)
	tree(b,Vector3(-8.2,0.05,145.9),true,3.9)
	vehicle(g,b,Vector3(7.02,0,124.25),"white",false,true,true)
	vehicle(g,b,Vector3(10.63,0,124.35),"dark",false,true,true)
	vehicle(g,b,Vector3(-8.33,0,128.45),"bus_blue",false,true,true)
	vehicle(g,b,Vector3(-4.23,0,139.05),"white",true,false,true)
	for p in [Vector3(12.36,0.04,121.04),Vector3(13.01,0.04,121.10),Vector3(-8.62,0.05,132.5)]:
		cone(b,p)
	for i in range(4):
		sidewalk_figures(b,Vector3(-7.45-0.55*(i%2),0.058,135.1+i*2.96),["blue","brown","red","ivory"][i])
	sidewalk_figures(b,Vector3(7.35,0.05,134.0),"navy")
	flush(g,root,b)
