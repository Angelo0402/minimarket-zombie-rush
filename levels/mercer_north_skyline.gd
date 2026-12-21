extends RefCounted
## Cosmetic backdrop beyond the reachable Mercer facade. All geometry is
## outside the campaign boundary and shares a handful of static batches.
static func build(game:Node3D,root:Node3D=null)->void:
	var parent:=root if is_instance_valid(root) else game
	if parent.has_node("MercerNorthSkyline"):
		return
	var skyline:=Node3D.new()
	skyline.name="MercerNorthSkyline"
	parent.add_child(skyline)
	var buildings:Array=[]
	var glints:Array=[]
	var trunks:Array=[]
	var foliage:Array=[]
	var dark:=Color("#141d2e")
	var indigo:=Color("#1c2a41")
	var dull:=Color("#26354a")
	var warm:=Color("#7c6460")
	var cold:=Color("#3f5c76")
	# Distant irregular roofs behind the on-map row, not a billboard wall.
	for i in range(11):
		var x := -40.0+float(i)*7.8
		var z := 98.0+float(i%3)*7.0
		var w := 4.8+float((i*5)%7)*0.49
		var h := 8.0+float((i*7)%11)*1.06
		var depth := 5.4+float(i%4)*1.14
		_block(buildings,Vector3(x,h*.5-0.7,z),Vector3(w,h,depth),dark.lerp(indigo,float(i%4)*.24))
		_block(buildings,Vector3(x+w*.11,h+.42,z),Vector3(w*.66,.84,depth*.74),dark)
		_block(buildings,Vector3(x+w*.10,h+1.2,z-.15),Vector3(w*.28,1.11,depth*.42),indigo)
		if i%3==0:
			_block(buildings,Vector3(x+w*.10,h+2.15,z-.15),Vector3(.17,2.05,.18),indigo)
			_block(glints,Vector3(x+w*.10,h+3.24,z-.17),Vector3(.20,.12,.20),Color("#834858"))
		for row in range(3):
			for col in range(4):
				if (row*9+col*5+i*7)%11>2:
					continue
				_block(glints,Vector3(x+w*(-.34+float(col)*.21),3.7+float(row)*1.67,z-depth*.5-.018),Vector3(.33,.42,.035),warm if (row+i)%3==0 else cold)
	# Intermediate service roofs/balconies and a horizon band make the street's
	# lower sightline feel connected; preserve the central door silhouette.
	for i in range(8):
		var side := -1.0 if i<4 else 1.0
		var index := float(i%4)
		var x := side*(5.8+6.4*index)
		var z := 84.0+3.2*float(i%3)
		var h := 4.9+float((i*2)%5)*.63
		_block(buildings,Vector3(x,h*.5-.3,z),Vector3(5.35,h,3.7),indigo)
		_block(buildings,Vector3(x,h-.12,z-.16),Vector3(5.59,.29,3.84),dull)
		for j in range(3):
			var yy:=1.18+float(j)*1.41
			if yy>=h:
				continue
			_block(buildings,Vector3(x,yy,z-1.88),Vector3(5.4,.108,.18),dark)
			for u in range(3):
				var xx:=x+float(u-1)*1.58
				_block(buildings,Vector3(xx,yy+.47,z-1.86),Vector3(.95,.74,.10),dark)
				if (u+j+i)%4==0:
					_block(glints,Vector3(xx+.19,yy+.55,z-1.924),Vector3(.23,.30,.035),cold)
	_service_backdrop(buildings,dark,indigo,dull)

	for i in range(6):
		var side := -1.0 if i<3 else 1.0
		var x := side*(4.24+float(i%3)*4.8)
		var z := 81.35+float(i%3)*2.28
		var h := 5.1+float((i*3)%5)*.29
		var base := Vector3(x,-.25,z)
		var top:=base+Vector3(side*.51,h,.26)
		_between(trunks,base,top,.19,dark)
		for leaf in range(7):
			var yaw:=TAU*float(leaf)/7.0+float(i)*.43
			var along:=Vector3(cos(yaw),-.12,sin(yaw))
			var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,-.19)
			foliage.append([Transform3D(basis.scaled(Vector3(2.34,.14,.48)),top+along*.96),dark.lerp(Color("#24373e"),float(leaf%3)*.27)])
		if i%3==0:
			var post:=base+Vector3(side*.88,0,-.57)
			_between(trunks,post,post+Vector3.UP*3.9,.10,indigo)
			_block(buildings,post+Vector3(-side*.34,3.88,0),Vector3(.74,.083,.10),dark)
			_block(glints,post+Vector3(-side*.63,3.83,0),Vector3(.27,.081,.18),warm)

	var box:=BoxMesh.new()
	var pole:=CylinderMesh.new()
	pole.top_radius=.35
	pole.bottom_radius=.50
	pole.height=1.0
	pole.radial_segments=7
	pole.rings=0
	var frond:=SphereMesh.new()
	frond.radial_segments=7
	frond.rings=3
	_batch(skyline,"SteppedRoofsAndFacades",box,buildings)
	_batch(skyline,"WindowAndLampGlints",box,glints)
	_batch(skyline,"PalmAndLampPoles",pole,trunks)
	_batch(skyline,"PalmFronds",frond,foliage)

# Thread a low sealed utility roof between the existing inner skyline
# blocks, beyond the solid north wall. No arch, roadway, lit door or sign.
static func _service_backdrop(items:Array,dark:Color,indigo:Color,dull:Color)->void:
	_block(items,Vector3(.10,2.62,91.40),Vector3(4.20,5.76,4.60),dark.lerp(indigo,.62))
	_block(items,Vector3(.10,5.57,91.40),Vector3(4.32,.23,4.67),dark)
	_block(items,Vector3(.10,5.68,89.11),Vector3(4.30,.31,.12),dull.lerp(indigo,.69))
	_block(items,Vector3(-1.24,6.08,91.51),Vector3(1.23,.86,1.92),dark)
	_block(items,Vector3(-1.23,6.53,91.52),Vector3(1.36,.12,1.98),indigo)
	_block(items,Vector3(.81,5.91,91.93),Vector3(1.36,.60,1.43),indigo)
	_block(items,Vector3(.81,6.23,91.93),Vector3(1.53,.15,1.61),dark)
	for i in range(3):
		_block(items,Vector3(.34+.43*float(i),6.44+.10*float(i%2),91.91),Vector3(.22,.38,.24),dark)
		_block(items,Vector3(.34+.43*float(i),6.66+.10*float(i%2),91.91),Vector3(.32,.088,.31),dull.lerp(indigo,.72))

static func _block(items:Array,p:Vector3,dims:Vector3,tint:Color)->void:
	items.append([Transform3D(Basis.from_scale(dims),p),tint])

static func _between(items:Array,a:Vector3,b:Vector3,w:float,tint:Color)->void:
	var basis:=Basis(Quaternion(Vector3.UP,a.direction_to(b)))*Basis.from_scale(Vector3(w,a.distance_to(b),w))
	items.append([Transform3D(basis,(a+b)*.5),tint])

static func _batch(parent:Node3D,label:String,mesh:Mesh,items:Array)->void:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=items.size()
	var bounds:=AABB()
	for i in items.size():
		var row:Array=items[i]
		var pose:Transform3D=row[0]
		mm.set_instance_transform(i,pose)
		mm.set_instance_color(i,row[1])
		var item_bounds:=pose*mesh.get_aabb()
		bounds=item_bounds if i==0 else bounds.merge(item_bounds)
	mm.custom_aabb=bounds
	var draw:=MultiMeshInstance3D.new()
	draw.name=label
	draw.multimesh=mm
	draw.material_override=mat
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(draw)
