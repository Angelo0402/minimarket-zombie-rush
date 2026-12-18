extends RefCounted
## Dressing only: batched original block art, without hitboxes, interactions,
## animation, new lights, or changes to campaign routing.

static func part(out:Array,p:Vector3,s:Vector3,c:String)->void:
	out.append([Transform3D(Basis.from_scale(s),p),Color(c)])

static func mounted(g:Node3D,layer_name:String,pieces:Array)->Node3D:
	var root:=Node3D.new()
	root.name=layer_name
	g.add_child(root)
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=BoxMesh.new()
	mesh.instance_count=pieces.size()
	for i in range(pieces.size()):
		mesh.set_instance_transform(i,pieces[i][0])
		mesh.set_instance_color(i,pieces[i][1])
	var batch:=MultiMeshInstance3D.new()
	batch.name="BatchedOriginalFixtures"
	batch.multimesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color.WHITE
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.87
	batch.material_override=mat
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(batch)
	return root

static func store_label(root:Node3D,words:String,where:Vector3,pixels:float,ink:String,turn:=0.0)->void:
	var label:=Label3D.new()
	label.text=words
	label.position=where
	label.rotation.y=turn
	label.pixel_size=pixels
	label.font_size=36
	label.modulate=Color(ink)
	label.outline_size=0
	label.shaded=false
	root.add_child(label)

static func frozen(g:Node3D)->void:
	const FRAME:="#24394b"
	const BLUE:="#477592"
	const WHITE:="#e3eeeb"
	const YELLOW:="#eab861"
	const DIRT:="#6d848b"
	var p:Array=[]
	for side in [-1.0,1.0]:
		var deck:float=6.68*side
		var face:float=deck-side*1.095
		var z:=4.65 if side<0.0 else 10.55
		var len:=9.35 if side<0.0 else 6.35
		# Cold-chain carriage IDs, side access hatch and working-height latch.
		part(p,Vector3(face,1.37,z),Vector3(0.045,0.41,1.82),FRAME)
		part(p,Vector3(face-side*0.029,1.37,z),Vector3(0.025,0.33,1.72),BLUE)
		part(p,Vector3(face,0.64,z+len*0.30),Vector3(0.045,0.33,1.25),FRAME)
		for i in range(6):
			part(p,Vector3(face-side*0.033,0.64,z+len*0.30-0.48+0.19*float(i)),Vector3(0.020,0.16,0.032),DIRT)
		part(p,Vector3(face,1.31,z-len*0.36),Vector3(0.047,0.66,0.54),FRAME)
		part(p,Vector3(face-side*0.028,1.46,z-len*0.36),Vector3(0.025,0.19,0.33),WHITE)
		part(p,Vector3(face-side*0.035,1.22,z-len*0.36+0.17),Vector3(0.018,0.11,0.032),YELLOW)
		for i in range(4):
			var step:=z+(float(i)-1.5)*len*0.225
			part(p,Vector3(face,0.38,step),Vector3(0.043,0.17,0.44),DIRT)
		# Faded safety stripe follows the train edge; stays flat and walkable.
		for j in range(26):
			var at:float=-6.15+float(j)*0.93
			part(p,Vector3(side*4.79,0.016,at),Vector3(0.11,0.004,0.58),YELLOW if j%4!=0 else DIRT)
		# Industrial decals and ice scuffs are pale irregular flecks, not props.
		for i in range(29):
			var at:float=-6.42+fmod(float(i)*3.973,24.4)
			var x:float=side*(2.46+fmod(float(i)*0.271,1.92))
			part(p,Vector3(x,0.009,at),Vector3(0.023+float(i%4)*0.024,0.003,0.065+float(i%5)*0.133),WHITE if i%7==0 else DIRT)
	for side in [-1.0,1.0]:
		var x:float=side*4.65
		# Workbench/control face nested in the already solid back wall.
		part(p,Vector3(x,1.47,-8.305),Vector3(1.94,1.25,0.13),FRAME)
		part(p,Vector3(x,1.51,-8.226),Vector3(1.78,1.03,0.05),BLUE)
		part(p,Vector3(x,2.07,-8.21),Vector3(1.79,0.22,0.045),YELLOW)
		for i in range(5):
			part(p,Vector3(x-0.54+float(i)*0.27,1.31,-8.193),Vector3(0.112,0.24,0.027),WHITE if i%3==0 else DIRT)
		for i in range(3):
			part(p,Vector3(x-0.54+float(i)*0.27,1.75,-8.189),Vector3(0.09,0.056,0.026),YELLOW)
	var rt:=mounted(g,"FrozenDepotDetail",p)
	store_label(rt,"COLD STORAGE / 03",Vector3(-5.533,1.38,4.65),0.0032,WHITE,PI/2.0)
	store_label(rt,"REFRIGERATED / 04",Vector3(5.533,1.38,10.55),0.0030,WHITE,-PI/2.0)
	store_label(rt,"TEMPERATURE LOG",Vector3(-4.65,2.073,-8.180),0.003,FRAME)
	store_label(rt,"LOADING CONTROL",Vector3(4.65,2.073,-8.180),0.003,FRAME)

static func boiler(g:Node3D)->void:
	const PANEL:="#36383c"
	const BRASS:="#ad784a"
	const BOLT:="#b3ac93"
	const RUST:="#775048"
	const BLACK:="#232226"
	const CREAM:="#dfc28c"
	const RED:="#be675b"
	var p:Array=[]
	for side in [-1.0,1.0]:
		var wallx:float=7.36*side
		var face:float=wallx-side*0.064
		for j in range(6):
			var z:=17.2-float(j)*4.4
			# Pipe collars, fastening plates, analog housings and coded labels.
			part(p,Vector3(6.45*side,2.62,z+0.78),Vector3(0.29,0.32,0.16),BRASS)
			part(p,Vector3(6.45*side,2.62,z+1.03),Vector3(0.28,0.30,0.10),RUST)
			part(p,Vector3(6.86*side,2.99,z+0.38),Vector3(0.40,0.37,0.13),RUST)
			part(p,Vector3(wallx,1.21,z+0.81),Vector3(0.09,0.72,1.35),PANEL)
			part(p,Vector3(face,1.31,z+0.81),Vector3(0.033,0.51,1.16),RUST)
			part(p,Vector3(face-side*0.026,1.42,z+0.63),Vector3(0.031,0.21,0.31),CREAM)
			part(p,Vector3(face-side*0.046,1.40,z+0.65),Vector3(0.013,0.10,0.024),BLACK)
			part(p,Vector3(face-side*0.028,1.28,z+1.09),Vector3(0.021,0.12,0.22),RED)
			for b in [-1.0,1.0]:
				part(p,Vector3(face-side*0.032,1.54,z+0.82+b*0.54),Vector3(0.028,0.057,0.054),BOLT)
		for i in range(16):
			var z:=17.75-float(i)*1.56
			# Broken painted edge marks; entirely below projectile/walk clearance.
			part(p,Vector3(side*5.22,0.015,z),Vector3(0.079,0.004,0.52),BRASS)
		for i in range(22):
			var z:=17.6-fmod(float(i)*3.392,25.55)
			var x:float=side*(1.42+fmod(float(i)*0.47,3.35))
			part(p,Vector3(x,0.014,z),Vector3(0.020+0.020*float(i%4),0.003,0.23+float(i%5)*0.15),RUST if i%4==0 else BLACK)
	# Hazard hatch and maintenance identification at the actual end wall.
	for i in range(10):
		part(p,Vector3(-1.845+0.41*float(i),0.25,-7.335),Vector3(0.19,0.21,0.03),BRASS if i%2==0 else BLACK)
	for side in [-1.0,1.0]:
		part(p,Vector3(4.45*side,2.17,-7.47),Vector3(1.82,0.67,0.08),PANEL)
		part(p,Vector3(4.45*side,2.39,-7.412),Vector3(1.68,0.19,0.038),BRASS)
		for i in range(4):
			part(p,Vector3(4.45*side-0.52+0.34*float(i),2.01,-7.41),Vector3(0.113,0.10,0.022),BOLT if i%3==0 else RED)
	var rt:=mounted(g,"BoilerTunnelDetail",p)
	store_label(rt,"PRESSURE",Vector3(-4.45,2.405,-7.385),0.0047,BLACK)
	store_label(rt,"SERVICE ONLY",Vector3(4.45,2.405,-7.385),0.0037,BLACK)
	for z in [17.2,8.4, -0.4]:
		store_label(rt,"STEAM / KEEP CLEAR",Vector3(-7.24,1.07,float(z)+0.82),0.00265,CREAM,PI/2.0)
		store_label(rt,"ISOLATION VALVE",Vector3(7.24,1.07,float(z)+0.82),0.0028,CREAM,-PI/2.0)
