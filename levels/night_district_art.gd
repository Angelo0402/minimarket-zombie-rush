extends RefCounted
## Original environment for optional Night District: staged service blocks and spill lane.
## Actual covers are registered separately as the bounds of the visible solid chassis.

const FLOOR := preload("res://levels/night_district_wet.gdshader")
const MATERIALS := {
	"iron": Color("#303a42"),"edge":Color("#596774"),"burnt":Color("#232a32"),"rubber":Color("#191e22"),
	"brick":Color("#38404a"),"plate":Color("#415057"),"rust":Color("#73443b"),"olive":Color("#566154"),
	"rib":Color("#616f68"),"sand":Color("#9b8872"),"blue":Color("#3d5265"),"glass":Color("#294251"),
	"warm":Color("#ffc874"),"cold":Color("#87cbe4"),"paper":Color("#85816b"),"dark_brown":Color("#494139"),
	"wood":Color("#695246")
}
const WRECK_WEST := Vector3(-5.15,0,14.08)
const WRECK_EAST := Vector3(5.42,0,8.24)
const BUS := Vector3(-5.50,0,2.35)
const FLOOR_SPAN:=Vector2(96.0,104.0)
var blocks:Dictionary={}
var root:Node3D

static func atmosphere_anchors()->Array[Vector3]:
	return [Vector3(-6.2,0,7.9),Vector3(6.5,0,16.9)]

static func build(game:Node3D, _world:WorldEnvironment)->void:
	var art:=new()
	art.root=Node3D.new()
	art.root.name="NightDistrictArt"
	game.add_child(art.root)
	art._floor()
	art._perimeter()
	art._street(game)
	art._finish()

func _floor()->void:
	var ground:=MeshInstance3D.new()
	ground.name="WetCrackedStreet"
	var plot:=PlaneMesh.new()
	plot.size=FLOOR_SPAN
	ground.mesh=plot
	ground.position=Vector3(0,-0.042,5.8)
	var wet:=ShaderMaterial.new()
	wet.shader=FLOOR
	ground.material_override=wet
	root.add_child(ground)

func _add(kind:String,p:Vector3,size:Vector3,yaw:=0.0, tilt:=0.0)->void:
	if not blocks.has(kind): blocks[kind]=[]
	var b:=Basis(Vector3.UP,yaw)
	if absf(tilt)>0.001: b=b*Basis(Vector3.BACK,tilt)
	blocks[kind].append(Transform3D(b*Basis.from_scale(size),p))

func _finish()->void:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	for key in blocks:
		var transforms:Array=blocks[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=transforms.size()
		var bounds:=AABB()
		for i in range(transforms.size()):
			var t:Transform3D=transforms[i]
			mm.set_instance_transform(i,t)
			var b:=t*AABB(Vector3(-0.5,-0.5,-0.5),Vector3.ONE)
			bounds=b if i==0 else bounds.merge(b)
		mm.custom_aabb=bounds
		var instance:=MultiMeshInstance3D.new()
		instance.name="Props_"+String(key)
		instance.multimesh=mm
		var m:=StandardMaterial3D.new()
		m.albedo_color=MATERIALS[key]
		m.roughness=0.72
		if key=="glass" or key=="edge": m.roughness=0.32
		if key=="warm" or key=="cold":
			m.emission_enabled=true
			m.emission=MATERIALS[key]
			m.emission_energy_multiplier=0.84 if key=="warm" else 0.65
		else:
			m.emission_enabled=true
			m.emission=MATERIALS[key]
			m.emission_energy_multiplier=0.10
		instance.material_override=m
		# Long shadows are kept on one main light, not each animated point light.
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)

func _cover(game:Node3D,p:Vector3,d:Vector3)->void:
	game.map_boxes.append(AABB(p-d*0.5,d))

func _perimeter()->void:
	for side in [-1,1]:
		var x:=float(side)*8.25
		for j in range(7):
			var z:=float(j)*3.75-6.8
			_add("edge",Vector3(x,0.88,z),Vector3(0.135,1.76,0.13))
			for h in [0.18,0.75,1.51]:
				if j<6: _add("iron",Vector3(x,h,z+1.86),Vector3(0.074,0.059,3.75))
			for picket in range(8):
				if j<6:
					_add("plate",Vector3(x,0.83,z+0.30+float(picket)*0.43),Vector3(0.043,1.38,0.037))
			if j==3 or j==5:
				_add("sand",Vector3(x-float(side)*0.107,1.12,z+0.78),Vector3(0.077,0.26,0.53))
		# Asphalt resolves into a raised loading strip and warehouse silhouettes outside play.
		_add("brick",Vector3(float(side)*9.17,0.04,6.16),Vector3(1.10,0.14,27.15))
		for z in [-5.4,5.4,16.2]:
			_add("iron",Vector3(float(side)*11.35,2.1,z),Vector3(2.1,4.2,10.55))
			_add("plate",Vector3(float(side)*11.22,4.17,z),Vector3(2.75,0.18,10.62))
			_add("burnt",Vector3(float(side)*10.24,1.32,z),Vector3(0.19,2.62,3.98))
			for rib in range(8):
				_add("edge",Vector3(float(side)*10.12,0.27+float(rib)*0.28,z),Vector3(0.087,0.047,3.87))
			_add("warm" if z==16.2 else "cold",Vector3(float(side)*10.08,2.83,z),Vector3(0.11,0.139,0.56))
	_container(Vector3(8.65,0,14.0),1.65,4.70,"olive")
	_evac_roof_stencil(Vector3(8.65,1.998,14.0))
	_container(Vector3(8.67,0,1.93),1.60,5.06,"blue")
	_container(Vector3(-9.33,0,7.0),1.70,5.10,"rust")
	_container(Vector3(-9.30,0,-3.1),1.68,4.5,"olive")
	for i in range(7):
		var x:=float(i)*2.35-7.05
		_add("brick",Vector3(x,0.42,-8.13),Vector3(2.24,0.84,0.65))
		_add("edge",Vector3(x,0.88,-8.13),Vector3(2.42,0.12,0.64))
	for p in [Vector3(-7.45,0,7.89),Vector3(7.57,0,17.0),Vector3(-7.6,0,-4.6)]:
		_add("iron",p+Vector3(0,1.3,0),Vector3(0.14,2.60,0.13))
		_add("iron",p+Vector3(-signf(p.x)*0.23,2.57,0),Vector3(0.58,0.13,0.23))
		_add("warm",p+Vector3(-signf(p.x)*0.43,2.53,0),Vector3(0.32,0.108,0.27))

func _evac_roof_stencil(c:Vector3)->void:
	# One old air-rescue marker painted onto the existing olive container.
	# +X is down and -Z is right in the production D9 overhead view.
	_add("burnt",c,Vector3(1.62,0.008,4.42))
	for n in [-1.0,1.0]:
		_add("sand",c+Vector3(float(n)*0.725,0.007,0),Vector3(0.055,0.006,4.30))
		_add("sand",c+Vector3(0,0.007,float(n)*2.10),Vector3(1.45,0.006,0.055))
	# Use existing batches: one rect per contiguous glyph run.
	# These custom 5x7 emergency stencils remain crisp under the game camera.
	var letters:=[["11111","10000","10000","11110","10000","10000","11111"],
		["10001","10001","10001","10001","10001","01010","00100"],
		["01110","10001","10001","11111","10001","10001","10001"],
		["01111","10000","10000","10000","10000","10000","01111"]]
	var glyph_w:=0.165
	var glyph_h:=0.16
	for glyph in range(letters.size()):
		for row in range(7):
			var bits:String=letters[glyph][row]
			var first:=-1
			for col in range(6):
				if col<5 and bits[col]=="1":
					if first<0: first=col
				elif first>=0:
					var gz:=1.78-(glyph*6.0+(first+col-1)*0.5)*glyph_w
					var gx:=(row-3.0)*glyph_h
					_add("cold",c+Vector3(gx,0.007,gz),Vector3(glyph_h+0.001,0.006,(col-first)*glyph_w+0.001))
					first=-1
	# Shallow missing-paint bars leave the outline readable at phone scale.
	for i in range(9):
		var x:=sin(float(i)*9.7)*0.66
		var z:=cos(float(i)*6.7)*1.99
		_add("burnt",c+Vector3(x,0.012,z),Vector3(0.025,0.005,0.055+float(i%3)*0.019))

func _container(base:Vector3,w:float,l:float,color:String)->void:
	_add(color,base+Vector3(0,0.96,0),Vector3(w,1.92,l))
	_add("iron",base+Vector3(0,1.93,0),Vector3(w+0.14,0.13,l+0.12))
	for x in [-w*0.5,w*0.5]:
		for i in range(12):
			_add("rib",base+Vector3(x,0.93,(float(i)-5.5)*l/12.1),Vector3(0.06,1.76,0.076))
		for z in [-l*0.50,l*0.50]:
			_add("plate",base+Vector3(x,0.96,z),Vector3(0.104,1.91,0.102))
	_add("sand",base+Vector3(-0.19,1.34,l*0.50+0.064),Vector3(0.46,0.20,0.075))

func _street(game:Node3D)->void:
	_wreck(game,WRECK_WEST,"burnt",false)
	_wreck(game,WRECK_EAST,"blue",true)
	_bus(game)
	for p in atmosphere_anchors():
		_add("iron",p+Vector3(0,0.036,0),Vector3(1.04,0.057,0.85),0.30)
		for h in range(4):
			_add("dark_brown",p+Vector3(float(h%2)*0.48-0.25,0.072,float(h/2)*0.24-0.45),Vector3(0.24,0.12,0.31),0.32*float(h))
	# Drain slots, patched utility covers, stenciled crossing and scattered flat debris.
	for loc in [Vector3(-6.98,0,12.0),Vector3(6.98,0,4.3),Vector3(-6.98,0,-3.12)]:
		_add("iron",loc+Vector3(0,0.002,0),Vector3(0.64,0.028,1.26))
		for i in range(7):
			_add("rubber",loc+Vector3(0,0.023,(float(i)-3.0)*0.157),Vector3(0.51,0.014,0.059))
	for j in range(8):
		var at:=Vector3(float(j)*0.69-2.415,0.004,1.05)
		var edge:=Vector3(0.383,0.018,0.93)
		if j%3==1: edge.z=0.62
		_add("paper",at,edge,0.018)
	var random:=RandomNumberGenerator.new()
	random.seed=822490
	for i in range(59):
		var sign_x:float= -1.0 if i%2==0 else 1.0
		var x:=sign_x*random.randf_range(3.84,7.52)
		var z:=random.randf_range(-6.90,18.95)
		var scale:=random.randf_range(0.045,0.19)
		var color:=["paper","dark_brown","plate","burnt","wood"][i%5] as String
		_add(color,Vector3(x,0.017,z),Vector3(scale*1.50,0.025,scale),random.randf_range(-3.0,3.0))
	for loc in [Vector3(7.45,0,12.0),Vector3(-7.47,0,9.35),Vector3(7.60,0,-4.4)]:
		_add("plate",loc+Vector3(0,0.21,0),Vector3(0.45,0.41,0.47),0.08)
		_add("edge",loc+Vector3(0,0.42,0),Vector3(0.49,0.064,0.51),0.08)

func _wreck(game:Node3D,p:Vector3,paint:String,headlight:bool)->void:
	var flip:=1.0 if headlight else -1.0
	_cover(game,p+Vector3(0,0.42,0),Vector3(1.59,0.84,2.77))
	_cover(game,p+Vector3(0,0.91,0.02),Vector3(1.14,0.52,1.41))
	_add(paint,p+Vector3(0,0.48,0),Vector3(1.59,0.64,2.78))
	_add("rubber",p+Vector3(0,0.19,0),Vector3(1.47,0.15,2.58))
	_add("iron",p+Vector3(0,0.80,0.04),Vector3(1.15,0.38,1.43))
	_add("glass" if headlight else "burnt",p+Vector3(0,0.93,0.02+0.65*flip),Vector3(1.10,0.31,0.12),0,0)
	_add("plate" if headlight else "iron",p+Vector3(-0.03,1.11,0.05),Vector3(1.11,0.15,1.23))
	_add("iron",p+Vector3(0,0.35,1.39*flip),Vector3(1.62,0.19,0.11))
	_add("burnt",p+Vector3(0,0.56,1.41*flip),Vector3(0.69,0.20,0.13))
	for side in [-1.0,1.0]:
		_add("cold" if headlight and side>0.0 else "edge",p+Vector3(side*0.55,0.58,1.39*flip),Vector3(0.29,0.14,0.16))
		_add("glass" if headlight else "rubber",p+Vector3(side*0.562,0.90,0.09),Vector3(0.026,0.26,1.15))
		for axle in [-0.83,0.82]:
			var wheel:=p+Vector3(side*0.785,0.275,axle)
			_add("rubber",wheel,Vector3(0.29,0.52,0.53))
			_add("edge",wheel+Vector3(side*0.151,0,0),Vector3(0.059,0.22,0.23))
	if not headlight:
		_add("iron",p+Vector3(0.065,0.74,-1.17),Vector3(1.40,0.097,0.60),0.10,0.17)
		_add("burnt",p+Vector3(-0.18,0.089,1.62),Vector3(0.74,0.12,0.33),0.14)

func _bus(game:Node3D)->void:
	# Overturned along z, belly and four wheels facing the traffic lane.
	_cover(game,BUS+Vector3(0,0.77,0),Vector3(2.22,1.54,4.56))
	_add("rust",BUS+Vector3(0,0.777,0),Vector3(2.22,1.53,4.56))
	_add("sand",BUS+Vector3(0,1.49,0),Vector3(2.19,0.119,4.49))
	_add("burnt",BUS+Vector3(1.141,0.75,0),Vector3(0.18,1.31,4.27))
	_add("plate",BUS+Vector3(1.25,0.74,0),Vector3(0.19,0.32,3.93))
	for j in range(5):
		var z:float=float(j)*0.78-1.55
		_add("iron",BUS+Vector3(-0.40,1.564,z),Vector3(0.73,0.081,0.63))
		_add("glass",BUS+Vector3(-0.40,1.612,z),Vector3(0.64,0.033,0.55))
		_add("edge",BUS+Vector3(-0.39,1.636,z+0.03),Vector3(0.028,0.048,0.55))
	for z in [-1.54,1.47]:
		for y in [0.31,1.19]:
			_add("rubber",BUS+Vector3(1.29,y,z),Vector3(0.37,0.59,0.59))
			_add("edge",BUS+Vector3(1.50,y,z),Vector3(0.095,0.27,0.27))
	_add("glass",BUS+Vector3(-0.18,1.08,-2.293),Vector3(1.32,0.55,0.105))
	_add("edge",BUS+Vector3(0,0.25,2.32),Vector3(1.83,0.19,0.22))
	_add("warm",BUS+Vector3(-0.83,0.52,2.299),Vector3(0.20,0.17,0.060))
