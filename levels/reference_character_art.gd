extends RefCounted
const FACE_DETAILS:=preload("res://zombie_face_details.gd")
## Decorative rigid voxel blocks mounted to existing joints. No driver or hitbox changes.

static var palette:Dictionary={}
static var unit:BoxMesh

static func mat(g:Node3D,hex:String,glow:=0.0)->Material:
	var key:="%s/%s"%[hex,glow]
	if not palette.has(key):
		palette[key]=g.mat(Color(hex),0.76,glow)
	return palette[key]

static func detail(g:Node3D,joint:Node3D,hex:String,blocks:Array,glow:=0.0)->void:
	if unit==null:
		unit=BoxMesh.new()
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=unit
	mesh.instance_count=blocks.size()
	for i in range(blocks.size()):
		var item:Array=blocks[i]
		var p:Vector3=item[0]
		var d:Vector3=item[1]
		mesh.set_instance_transform(i,Transform3D(Basis.from_scale(d),p))
	var display:=MultiMeshInstance3D.new()
	display.multimesh=mesh
	display.material_override=mat(g,hex,glow)
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joint.add_child(display)

static func apply(g:Node3D,rig:Skeleton3D,zombie:bool,kind:String)->void:
	var head:Node3D=rig.get_node("Visual_Head")
	var spine:Node3D=rig.get_node("Visual_Spine")
	if not zombie:
		for mesh in head.get_children():
			if mesh is MeshInstance3D and mesh.mesh is BoxMesh and absf(mesh.mesh.size.y-0.19)<0.003:
				mesh.hide()
		# Dense stepped crown and rear grid, not an enlarged cubic cap.
		detail(g,head,"#43251d",[
			[Vector3(0,0.345,0.021),Vector3(0.54,0.198,0.487)],
			[Vector3(-0.012,0.192,0.245),Vector3(0.504,0.246,0.109)],
			[Vector3(-0.249,0.238,0.105),Vector3(0.103,0.229,0.324)],
			[Vector3(0.252,0.230,0.112),Vector3(0.095,0.231,0.301)],
			[Vector3(-0.27,0.156,0.198),Vector3(0.072,0.109,0.117)],
			[Vector3(0.265,0.14,0.195),Vector3(0.068,0.106,0.117)]],0.047)
		detail(g,head,"#563021",[
			[Vector3(-0.19,0.32,0.267),Vector3(0.17,0.144,0.091)],
			[Vector3(-0.02,0.26,0.289),Vector3(0.158,0.141,0.082)],
			[Vector3(0.146,0.296,0.275),Vector3(0.158,0.156,0.099)],
			[Vector3(0.239,0.193,0.239),Vector3(0.111,0.108,0.122)],
			[Vector3(-0.128,0.116,0.259),Vector3(0.14,0.133,0.084)],
			[Vector3(0.021,0.106,0.267),Vector3(0.149,0.130,0.103)],
			[Vector3(-0.239,0.374,0.113),Vector3(0.156,0.147,0.163)],
			[Vector3(0.218,0.390,0.052),Vector3(0.137,0.116,0.191)]],0.10)
		detail(g,head,"#6b4132",[
			[Vector3(-0.150,0.433,-0.090),Vector3(0.164,0.108,0.204)],
			[Vector3(0.020,0.455,-0.051),Vector3(0.147,0.116,0.184)],
			[Vector3(0.122,0.417,0.128),Vector3(0.155,0.116,0.166)],
			[Vector3(-0.056,0.408,0.172),Vector3(0.152,0.146,0.193)],
			[Vector3(-0.197,0.388,0.254),Vector3(0.114,0.101,0.092)]],0.11)
		detail(g,head,"#825040",[
			[Vector3(-0.149,0.494,-0.139),Vector3(0.107,0.032,0.096)],
			[Vector3(0.120,0.480,0.154),Vector3(0.126,0.036,0.104)],
			[Vector3(0.041,0.511,-0.065),Vector3(0.102,0.031,0.109)]],0.12)
		detail(g,spine,"#f22c35",[
			[Vector3(-0.02,1.20,0.014),Vector3(0.68,0.12,0.40)],
			[Vector3(-0.31,1.19,0.22),Vector3(0.24,0.12,0.14)],
			[Vector3(-0.46,1.12,0.26),Vector3(0.22,0.135,0.13)],
			[Vector3(-0.61,1.07,0.29),Vector3(0.19,0.13,0.10)],
			[Vector3(-0.55,0.95,0.27),Vector3(0.133,0.16,0.10)]],0.40)
		detail(g,spine,"#a32031",[[Vector3(-0.34,1.05,0.25),Vector3(0.17,0.145,0.14)],[Vector3(-0.49,1.00,0.30),Vector3(0.16,0.12,0.10)],
			[Vector3(-0.61,0.872,0.32),Vector3(0.122,0.135,0.105)]],0.22)
		detail(g,spine,"#724631",[[Vector3(0,0.66,0.01),Vector3(0.62,0.15,0.37)],[Vector3(0.23,0.66,0.204),Vector3(0.15,0.19,0.09)]])
		for side in ["L","R"]:
			var leg:Node3D=rig.get_node("Visual_Leg_"+side)
			detail(g,leg,"#724733",[[Vector3(0,-0.43,-0.01),Vector3(0.262,0.13,0.312)],[Vector3(0,-0.51,-0.05),Vector3(0.28,0.13,0.37)]])
			detail(g,leg,"#382923",[[Vector3(0,-0.58,-0.06),Vector3(0.285,0.044,0.39)]])
		return
	decorate_zombie(g,rig,kind)

## A single cached MultiMesh for each styled joint. Colors packed per instance so
## stains, clothing and pixels do not each cost a new draw. Eyes are separate.
static var zombie_batches:Dictionary={}
static var voxel_material:StandardMaterial3D

static func block(out:Array,x:float,y:float,z:float,w:float,h:float,d:float,color:String)->void:
	out.append([Vector3(x,y,z),Vector3(w,h,d),Color(color)])

static func voxel(joint:Node3D,key:String,parts:Array)->void:
	if voxel_material==null:
		voxel_material=StandardMaterial3D.new()
		voxel_material.vertex_color_use_as_albedo=true
		voxel_material.roughness=0.86
	if unit==null:
		unit=BoxMesh.new()
	if not zombie_batches.has(key):
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=unit
		mm.instance_count=parts.size()
		for i in range(parts.size()):
			var b:Array=parts[i]
			mm.set_instance_transform(i,Transform3D(Basis.from_scale(b[1]),b[0]))
			mm.set_instance_color(i,b[2])
		zombie_batches[key]=mm
	var batch:=MultiMeshInstance3D.new()
	batch.name="ZombieVoxelDetails"
	batch.multimesh=zombie_batches[key]
	batch.material_override=voxel_material
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joint.add_child(batch)

static var zombie_form_mesh:SphereMesh

## Shared low-poly base forms: animated by the existing bone mounts.
static func zombie_form(g:Node3D,mount:Node3D,label:String,center:Vector3,form_scale:Vector3,shade:String,tilt:=0.0)->void:
	if zombie_form_mesh==null:
		zombie_form_mesh=SphereMesh.new()
		zombie_form_mesh.radial_segments=8
		zombie_form_mesh.rings=4
		zombie_form_mesh.radius=0.5
		zombie_form_mesh.height=1.0
	var form:=MeshInstance3D.new()
	form.name=label
	form.mesh=zombie_form_mesh
	form.material_override=mat(g,shade)
	form.position=center
	form.scale=form_scale
	form.rotation.z=tilt
	mount.add_child(form)

static func decorate_zombie(g:Node3D,rig:Skeleton3D,kind:String)->void:
	var actor:=rig.get_parent()
	var boss:bool=actor.get_meta("roof_boss",false) or actor.get_meta("d1_boss",false)
	var runner:=kind=="runner"
	var brute:=kind=="brute"
	var civilian:=false
	if kind=="walker" and not boss:
		var serial:int=g.get_meta("zombie_walker_art_serial",0)
		civilian=serial%2==1
		g.set_meta("zombie_walker_art_serial",serial+1)
	var key:="roof_boss" if boss else "walker_depot_civilian" if civilian else kind
	var head:Node3D=rig.get_node("Visual_Head")
	var spine:Node3D=rig.get_node("Visual_Spine")
	for mesh in head.get_children():
		# Retain mouth and stains; replace cube skin on the civilian variants.
		if mesh is MeshInstance3D and mesh.mesh is BoxMesh:
			var width:float=mesh.mesh.size.x
			if absf(width-0.59)<0.002 or absf(width-0.61)<0.002 or absf(width-0.115)<0.002 or (not boss and absf(width-0.58)<0.002):
				mesh.hide()
	var face:Array=[]
	var jaw:="#79594b" if civilian else "#9ab34e" if runner else "#95a749" if brute else "#a7b75e"
	if boss:
		block(face,0,0.10,0.251,0.57,0.45,0.051,jaw)
	else:
		var skull_width:=0.529 if civilian else 0.536 if runner else 0.65 if brute else 0.575
		zombie_form(g,head,"BeveledSkull",Vector3(-0.01,0.154,0.035),Vector3(skull_width,0.57,0.56),jaw,-0.045)
		zombie_form(g,head,"DroopingJaw",Vector3(0.032,-0.062,0.134),Vector3(skull_width*0.79,0.23,0.37),jaw,0.16)
	block(face,-0.268,0.095,-0.003,0.08,0.165,0.14,"#758e40")
	block(face,0.268,0.095,-0.003,0.08,0.18,0.13,"#9bb350")
	block(face,-0.134,0.178,0.285,0.168,0.139,0.038,"#2a3020")
	block(face,0.136,0.185,0.286,0.165,0.128,0.037,"#2a3020")
	block(face,-0.14,0.257,0.286,0.19,0.051,0.057,"#526338")
	block(face,0.137,0.264,0.286,0.174,0.051,0.057,"#617241")
	block(face,0.006,0.107,0.3,0.095,0.092,0.066,"#c2c971")
	block(face,-0.205,0.067,0.287,0.094,0.064,0.028,"#718a44")
	block(face,0.207,0.078,0.289,0.098,0.073,0.032,"#859645")
	block(face,0.01,-0.013,0.291,0.244,0.106,0.039,"#302330")
	block(face,-0.06,0.017,0.316,0.052,0.046,0.031,"#e7d9a6")
	block(face,0.037,0.015,0.316,0.049,0.041,0.031,"#c9c395")
	block(face,-0.01,-0.05,0.314,0.059,0.034,0.022,"#afa177")
	block(face,0.142,-0.016,0.297,0.084,0.043,0.036,"#853b48")
	block(face,0.167,-0.047,0.291,0.047,0.062,0.029,"#9b484c")
	block(face,-0.225,0.1,0.298,0.047,0.031,0.033,"#a18e5f")
	block(face,-0.195,0.129,0.3,0.049,0.028,0.03,"#b29369")
	if runner:
		# Purple snapback; pale strip and broad brim read at thumbnail size.
		block(face,0,0.346,-0.015,0.58,0.135,0.50,"#44365a")
		block(face,-0.019,0.408,-0.029,0.495,0.079,0.411,"#68507e")
		block(face,0,0.298,0.018,0.59,0.071,0.541,"#8e65ad")
		block(face,0.019,0.298,0.307,0.414,0.061,0.227,"#553869")
		block(face,-0.127,0.454,-0.013,0.19,0.026,0.22,"#8b6aa3")
		block(face,-0.02,0.31,0.296,0.135,0.047,0.027,"#c8a9d7")
	elif brute and not boss:
		# Warehouse cap: gray segmented shell, orange panel. Boss uses its authored yellow hardhat.
		block(face,0,0.35,0,0.62,0.153,0.547,"#35454b")
		block(face,0.008,0.429,-0.022,0.505,0.08,0.444,"#5e6d67")
		block(face,0.0,0.301,0.186,0.64,0.079,0.475,"#304048")
		block(face,0.0,0.319,0.411,0.532,0.039,0.043,"#efa34a")
		block(face,-0.141,0.426,0.205,0.185,0.105,0.062,"#b57556")
	elif civilian:
		# Original depot worker: crown twists and an asymmetric rear braid.
		zombie_form(g,head,"TwistCrown",Vector3(0,0.333,-0.044),Vector3(0.548,0.236,0.523),"#2b2025")
		for i in range(5):
			zombie_form(g,head,"CroppedTwist"+str(i),Vector3(-0.20+float(i)*0.10,0.402+float(i%2)*0.029,0.013),Vector3(0.14,0.16,0.34),"#412e32",0.21)
		zombie_form(g,head,"RearBraid",Vector3(-0.175,0.068,-0.233),Vector3(0.143,0.445,0.155),"#2c2228",-0.19)
	elif not boss:
		# Square wind-swept chestnut tuft and chunky jagged sideburns.
		block(face,0,0.351,-0.015,0.6,0.155,0.516,"#4a302c")
		block(face,-0.109,0.43,0.023,0.30,0.086,0.425,"#73503b")
		block(face,-0.177,0.482,0.093,0.183,0.055,0.273,"#936746")
		block(face,0.151,0.405,-0.042,0.198,0.095,0.413,"#664432")
		block(face,-0.20,0.324,0.267,0.18,0.126,0.092,"#7f533c")
		block(face,-0.266,0.248,0.239,0.086,0.098,0.125,"#6d4634")
		block(face,0.244,0.28,0.233,0.108,0.098,0.091,"#5b3b33")
		block(face,-0.275,0.315,-0.111,0.069,0.12,0.22,"#5a4036")
	voxel(head,key+"/head",face)
	var eye:="#f4f87c" if runner else "#ffe277"
	detail(g,head,eye,[[Vector3(-0.137,0.181,0.318),Vector3(0.11,0.090,0.026)],[Vector3(0.137,0.189,0.318),Vector3(0.11,0.082,0.026)]],0.66)
	var torso:Array=[]
	var top:="#27625d" if civilian else "#6e487b" if runner else "#625450" if boss else "#915d4c" if brute else "#c8bea1"
	var shadow:="#253e42" if civilian else "#412d50" if runner else "#3d4447" if brute else "#9a907d"
	var accent:="#4fc4b3" if runner else "#eea744" if brute else "#a55548"
	if boss:
		block(torso,0,0.893,0.005,0.619,0.544,0.356,top)
	else:
		for mesh in spine.get_children():
			if mesh is MeshInstance3D and mesh.mesh is BoxMesh and absf(mesh.mesh.size.x-0.61)<0.002:
				mesh.hide()
		var chest_width:=0.613 if civilian else 0.565 if runner else 0.89 if brute else 0.658
		zombie_form(g,spine,"ShapedJacket",Vector3(0,0.955,0.004),Vector3(chest_width,0.54,0.435),top,-0.07 if not brute else 0.04)
		zombie_form(g,spine,"ShapedWaist",Vector3(0.022,0.76,0.004),Vector3(chest_width*(0.70 if runner else 0.77 if civilian else 0.79),0.37,0.39),shadow,0.10)
		if brute:
			zombie_form(g,spine,"HeavyWorkwearShoulder",Vector3(-0.34,1.09,0.02),Vector3(0.37,0.29,0.43),top,0.32)
		elif not runner and not civilian:
			zombie_form(g,spine,"CrossbodySatchel",Vector3(0.27,0.79,-0.115),Vector3(0.31,0.41,0.37),"#675243",0.25)
	block(torso,-0.21,0.769,0.018,0.198,0.21,0.357,shadow)
	block(torso,0.189,0.674,0.007,0.193,0.062,0.362,shadow)
	block(torso,0.017,1.155,0.003,0.29,0.051,0.362,shadow)
	block(torso,-0.038,0.764,0.19,0.062,0.289,0.027,shadow)
	block(torso,0.129,0.947,-0.182,0.293,0.307,0.025,shadow)
	if runner:
		# Track jacket broken zipper and graphic back number.
		block(torso,0.003,0.917,0.191,0.047,0.427,0.027,"#cfbed4")
		block(torso,0.16,1.045,0.19,0.20,0.062,0.052,accent)
		block(torso,-0.176,0.735,0.19,0.154,0.064,0.045,accent)
		block(torso,0.0,0.977,-0.201,0.31,0.071,0.041,accent)
		block(torso,0.06,0.886,-0.202,0.083,0.16,0.043,accent)
	elif brute and not boss:
		block(torso,-0.204,0.887,0.192,0.158,0.514,0.053,"#ce703e")
		block(torso,0.208,0.887,0.192,0.156,0.516,0.052,"#ce703e")
		block(torso,0,0.868,-0.19,0.57,0.431,0.067,"#c97142")
		block(torso,-0.2,0.886,0.224,0.067,0.491,0.018,"#e1ce9d")
		block(torso,0.202,0.887,0.224,0.067,0.492,0.018,"#e1ce9d")
		block(torso,0,0.81,-0.231,0.54,0.087,0.024,"#efcc99")
	elif civilian:
		block(torso,-0.16,1.077,0.188,0.19,0.063,0.05,"#8ca7a0")
		block(torso,0.151,0.736,0.197,0.144,0.102,0.039,"#67544b")
		block(torso,0,0.989,-0.204,0.52,0.082,0.038,"#6a9285")
		block(torso,-0.124,0.889,-0.192,0.22,0.152,0.055,"#365553")
	elif not boss:
		# Shredded collar, crooked tie, dark pixel stains, rear seam.
		block(torso,-0.099,1.09,0.193,0.119,0.104,0.043,"#e7d9ba")
		block(torso,0.065,1.061,0.192,0.101,0.096,0.04,"#e0d2b6")
		block(torso,0.001,1.03,0.224,0.079,0.083,0.044,"#863c4b")
		block(torso,0.037,0.913,0.214,0.082,0.177,0.036,"#9f5952")
		block(torso,0.067,0.811,0.206,0.093,0.074,0.028,accent)
		block(torso,-0.195,0.941,0.198,0.115,0.076,0.036,"#8a584f")
		block(torso,-0.164,0.898,0.197,0.071,0.074,0.031,"#9a6655")
		block(torso,0.216,0.705,0.193,0.082,0.104,0.032,"#768a43")
	voxel(spine,key+"/spine",torso)
	if not boss:
		var form:="civilian" if civilian else "runner" if runner else "brute" if brute else "walker"
		_add_folded_uniform(spine,form)
		FACE_DETAILS.install_native(head,spine,form)
	for side in ["L","R"]:
		var arm:Node3D=rig.get_node("Visual_Arm_"+side)
		var leg:Node3D=rig.get_node("Visual_Leg_"+side)
		if civilian:
			for piece in arm.get_children():
				if piece is MeshInstance3D and piece.mesh is BoxMesh and piece.position.y<-0.20:
					piece.material_override=mat(g,"#79594b")
		var hand:Array=[]
		var shoe:Array=[]
		var sl:=0.109 if brute else 0.08
		if not boss:
			block(hand,0,-0.064,0.009,0.258 if brute else 0.201,0.204 if brute else 0.188,0.285 if brute else 0.242,top)
			block(hand,0,-0.124,0.123 if brute else 0.105,0.209 if brute else 0.171,0.083,0.085,accent if runner or brute else shadow)
			block(hand,sl,-0.304,0.037,0.069,0.152,0.151,"#7e5d4f" if civilian else "#748741")
			block(hand,-sl,-0.465,0.065,0.08,0.127,0.115,"#967161" if civilian else "#bac363")
			if side=="L":
				block(hand,0,-0.408,0.007,0.238 if brute else 0.178,0.069,0.238 if brute else 0.197,"#565342" if brute else "#8f654f")
			voxel(arm,key+"/arm/"+side,hand)
		var rubber:="#d5d6a6" if runner else "#3b382f" if brute else "#a89d7c"
		var uppers:="#735497" if runner else "#504348" if brute else "#514737"
		block(shoe,0,-0.231,0.143,0.237,0.223,0.045,shadow)
		if side=="L":
			block(shoe,-0.013,-0.351,0.151,0.14,0.106,0.059,"#99aa57")
			block(shoe,0.075,-0.291,0.153,0.075,0.067,0.064,rubber)
		block(shoe,0,-0.529,0.061,0.274,0.126,0.364,uppers)
		block(shoe,0,-0.581,0.062,0.28,0.047,0.366,rubber)
		block(shoe,0,-0.491,0.192,0.178,0.037,0.106,accent if runner else uppers)
		voxel(leg,key+"/leg/"+side,shoe)


# Garment contour layers: cached native art only. One surface on the existing
# spine attachment, with no runtime transforms, lights, collision or clip edits.
static var uniform_layers:Dictionary={}
static var uniform_surface:StandardMaterial3D

static func _add_folded_uniform(spine:Node3D,style:String)->void:
	if not uniform_layers.has(style):
		uniform_layers[style]=_uniform_mesh(style)
	var n:=MeshInstance3D.new()
	n.name="NativeDrapedUniform_"+style
	n.mesh=uniform_layers[style]
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spine.add_child(n)

static func _uniform_mesh(style:String)->ArrayMesh:
	var b:=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Five tapered cross-section rings, off-center seams and one loose corner
	# rather than duplicating symmetrical rectangles over the rig.
	match style:
		"walker":
			_drape(b,[Vector3(-.09,.65,0),Vector3(-.032,.91,.008),Vector3(-.037,1.17,.009)],Vector3(.53,.67,.31),Vector3(.347,.409,.322),Color("#a69c82"),.071)
			_drape(b,[Vector3(.247,.79,-.02),Vector3(.281,.94,.007),Vector3(.244,1.095,.002)],Vector3(.11,.23,.138),Vector3(.17,.271,.224),Color("#776c60"),-.022)
		"civilian":
			_drape(b,[Vector3(.058,.60,.008),Vector3(.017,.86,.012),Vector3(-.016,1.168,-.006)],Vector3(.442,.565,.328),Vector3(.348,.438,.285),Color("#305b55"),-.061)
			_drape(b,[Vector3(-.262,.818,.038),Vector3(-.253,1.043,.013),Vector3(-.193,1.162,.009)],Vector3(.155,.219,.10),Vector3(.221,.312,.172),Color("#416960"),-.025)
		"runner":
			_drape(b,[Vector3(.036,.679,.034),Vector3(.018,.923,.012),Vector3(.033,1.181,.004)],Vector3(.394,.572,.31),Vector3(.32,.368,.316),Color("#70537b"),-.041)
			_drape(b,[Vector3(.179,.787,-.163),Vector3(.204,.942,-.166),Vector3(.098,1.127,-.174)],Vector3(.12,.23,.091),Vector3(.074,.103,.072),Color("#426c6c"),.028)
		"brute":
			_drape(b,[Vector3(.088,.607,.032),Vector3(.016,.949,.02),Vector3(-.08,1.216,.018)],Vector3(.602,.847,.45),Vector3(.39,.467,.384),Color("#82583f"),.091)
			_drape(b,[Vector3(-.331,.926,.023),Vector3(-.384,1.088,.018),Vector3(-.321,1.187,.017)],Vector3(.34,.376,.214),Vector3(.331,.466,.309),Color("#ad7349"),-.022)
	if uniform_surface==null:
		uniform_surface=StandardMaterial3D.new()
		uniform_surface.vertex_color_use_as_albedo=true
		uniform_surface.cull_mode=BaseMaterial3D.CULL_DISABLED
		uniform_surface.roughness=.87
	b.set_material(uniform_surface)
	return b.commit()

static func _drape(b:SurfaceTool,anchors:Array[Vector3],width:Vector3,depth:Vector3,tint:Color,tear:float)->void:
	for r in range(2):
		for k in range(8):
			var a:=_seam(anchors,width,depth,tear,r,k)
			var c:=_seam(anchors,width,depth,tear,r+1,k+1)
			var d:=_seam(anchors,width,depth,tear,r,k+1)
			var e:=_seam(anchors,width,depth,tear,r+1,k)
			_fabric_tri(b,a,c,d,tint.darkened(.035*float(k%3)),anchors[r])
			_fabric_tri(b,a,e,c,tint.darkened(.035*float(k%3)),anchors[r])
	for r in [0,2]:
		for k in range(8):
			_fabric_tri(b,anchors[r],_seam(anchors,width,depth,tear,r,k),_seam(anchors,width,depth,tear,r,k+1),tint.darkened(.16),anchors[1])

static func _seam(anchors:Array[Vector3],width:Vector3,depth:Vector3,tear:float,r:int,k:int)->Vector3:
	var t:=TAU*float(k)/8.0
	var fold:=.018 if k%3==0 else -.011
	var rag:=tear*(.79 if k%2==0 else -.68) if r==0 else (tear*.20 if k%3==0 else 0.0)
	return anchors[r]+Vector3(cos(t)*(width[r]*.5+fold),rag,sin(t)*(depth[r]*.5+fold))

static func _fabric_tri(b:SurfaceTool,a:Vector3,c:Vector3,d:Vector3,tint:Color,center:Vector3)->void:
	var n:=(c-a).cross(d-a).normalized()
	if n.dot((a+c+d)/3.0-center)<0.0:
		n=-n
	for p in [a,c,d]:
		b.set_normal(n)
		b.set_color(tint)
		b.add_vertex(p)
