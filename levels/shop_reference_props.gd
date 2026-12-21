extends RefCounted
## Material-batched, non-blocking details on the original minimarket fixtures.
## Reuse this pattern in other interiors: mark purpose at shoulder distance;
## cluster each trim/label within its host, keep the walking footprint unchanged.

const COLORS:Dictionary={
	"charcoal":"#202221","rib":"#373b38","rubber_edge":"#454642","steel":"#626b68",
	"oak":"#805137","oak_dark":"#694630","oak_heavy":"#61432f","oak_warm":"#9b6945",
	"worn":"#ab8157","paper":"#ece1c6","white":"#f5eddb","stamp":"#343e42",
	"red":"#a94642","blue":"#345a86","sun":"#d2aa51","lime":"#778653",
	"teal":"#478584","purple":"#775975","box":"#866344","box_cut":"#b69068",
	"wine":"#414936","red_wine":"#573b42","silver":"#a9b4b2","bag":"#ab886a",
	"bag_shadow":"#87664e","bag_light":"#c0a27c","stain":"#785744",
	"brown_ink":"#74503b","orange":"#ba7541","green":"#617643"
}

static func form(b:Array,key:String,p:Vector3,s:Vector3,angle:=0.0)->void:
	b.append([Transform3D(Basis(Vector3.BACK,angle).scaled_local(s),p),Color(COLORS[key])])

static func visuals(root:Node3D,blocks:Array,part:String,roughness:=0.8)->void:
	if blocks.is_empty():
		return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=BoxMesh.new()
	mm.instance_count=blocks.size()
	for i in range(blocks.size()):
		mm.set_instance_transform(i,blocks[i][0])
		mm.set_instance_color(i,blocks[i][1])
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=roughness
	var model:=MultiMeshInstance3D.new()
	model.name=part
	model.multimesh=mm
	model.material_override=m
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(model)

static func label(root:Node3D,words:String,p:Vector3,ink:String,size:=0.0030,turn:=0.0)->void:
	var n:=Label3D.new()
	n.text=words
	n.position=p
	n.rotation.y=turn
	n.pixel_size=size
	n.font_size=33
	n.modulate=Color(COLORS[ink])
	n.outline_size=0
	n.shaded=true
	root.add_child(n)

static func mats_and_cooler_labels(root:Node3D)->void:
	var rough:Array=[]
	# Black ribbed runners on the floor in front of the left glass fronts.
	# Keep the inner blue light spill free at each end and in the traffic lane.
	for z in [3.55,-2.13]:
		form(rough,"charcoal",Vector3(-4.30,0.014,float(z)),Vector3(1.04,0.025,4.29))
		for x in [-4.804,-3.796]:
			form(rough,"rubber_edge",Vector3(float(x),0.032,float(z)),Vector3(0.035,0.010,4.27))
		for i in range(26):
			form(rough,"rib" if i%3!=0 else "rubber_edge",Vector3(-4.30,0.029,float(z)-2.04+0.162*float(i)),Vector3(0.99,0.009,0.018))
		# Solid flat ends, wear and maintenance marker; no collider.
		for end in [-1,1]:
			form(rough,"rubber_edge",Vector3(-4.30,0.031,float(z)+2.145*float(end)),Vector3(1.02,0.012,0.031))
	visuals(root,rough,"CoolerRubberMats",0.98)
	var product:Array=[]
	var palette:=["paper","red","teal","blue","lime","sun","purple"]
	for bay in range(6):
		var z:=5.2-float(bay)*1.95
		# Per-door controls and subtle reflected split edge articulate glass.
		form(product,"steel",Vector3(-4.976,2.44,z),Vector3(0.033,0.10,1.46))
		form(product,"silver",Vector3(-4.953,2.426,z+0.63),Vector3(0.012,0.024,0.133))
		form(product,"white",Vector3(-4.95,2.426,z+0.64),Vector3(0.013,0.012,0.095))
		for row in range(4):
			var y:=0.61+float(row)*0.445
			for item in range(7):
				var tz:=z-0.59+float(item)*0.195
				var h:=0.17+float((item+row+bay)%3)*0.047
				var key:String=palette[(item+2*row+bay)%palette.size()]
				if (row+bay)%3==0:
					# Bottle shoulder, neck and cap rise above the packaged row.
					form(product,key,Vector3(-5.083,y+0.022+h,tz),Vector3(0.148,0.048,0.105))
					form(product,key,Vector3(-5.084,y+0.067+h,tz),Vector3(0.082,0.076,0.068))
					form(product,"white" if item%3==0 else "silver",Vector3(-5.084,y+0.108+h,tz),Vector3(0.097,0.022,0.083))
					form(product,key,Vector3(-4.956,y+h*0.62,tz-0.012),Vector3(0.015,0.035,0.079))
				elif item%2!=0:
					# Metallic pull tab and a short colored nutrition panel.
					form(product,"silver",Vector3(-5.080,y+0.030+h,tz),Vector3(0.165,0.014,0.147))
					form(product,"stamp",Vector3(-5.033,y+0.040+h,tz),Vector3(0.043,0.007,0.037))
					form(product,key,Vector3(-4.956,y+h*0.63,tz),Vector3(0.012,0.025,0.092))
	visuals(root,product,"GlassCaseLabelsAndBottleProfiles",0.53)

static func flag_us(b:Array,x:float,y:float)->void:
	var w:=1.0
	var h:=1.48
	var z:=-8.53
	form(b,"oak_heavy",Vector3(x,y+0.51*h,z-0.02),Vector3(w+0.16,0.043,0.062))
	form(b,"white",Vector3(x,y,z),Vector3(w,h,0.024))
	# Vertical display: rotated field at upper-left of visible cloth.
	for stripe in range(0,13,2):
		form(b,"red",Vector3(x-w/2.0+(float(stripe)+0.5)*w/13.0,y,z+0.014),Vector3(w/13.0,h,0.016))
	form(b,"blue",Vector3(x-w*0.233,y+h*0.282,z+0.026),Vector3(w*0.54,h*0.44,0.022))
	for row in range(9):
		var count:=6 if row%2==0 else 5
		for col in range(count):
			var sx:=x-0.463+float(col)*0.084+0.041*float(row%2)
			var sy:=y+0.690-0.069*float(row)
			form(b,"white",Vector3(sx,sy,z+0.044),Vector3(0.022,0.022,0.009))

static func flag_florida(b:Array,x:float,y:float)->void:
	var z:=-8.53
	form(b,"oak_heavy",Vector3(x,y+0.61,z-0.02),Vector3(1.66,0.040,0.061))
	form(b,"white",Vector3(x,y,z),Vector3(1.52,1.10,0.022))
	# Original red saltire, then an abstract state seal with shore and sun.
	for sign in [-1,1]:
		form(b,"red",Vector3(x,y,z+0.02),Vector3(1.77,0.113,0.018),float(sign)*0.581)
	for i in range(11):
		var dy:=float(i-5)*0.043
		var f:=sqrt(maxf(0.208*0.208-dy*dy,0.0002))*2.0
		form(b,"sun",Vector3(x,y+dy,z+0.036),Vector3(f,0.047,0.015))
	for i in range(7):
		var dy:=float(i-3)*0.040
		var f:=sqrt(maxf(0.144*0.144-dy*dy,0.0002))*2.0
		form(b,"teal" if i<3 else "paper",Vector3(x,y+dy,z+0.047),Vector3(f,0.043,0.015))
	form(b,"lime",Vector3(x-0.067,y+0.063,z+0.058),Vector3(0.070,0.101,0.012))
	form(b,"orange",Vector3(x+0.057,y+0.062,z+0.058),Vector3(0.056,0.050,0.012))

static func wood_and_souvenirs(root:Node3D)->void:
	var b:Array=[]
	# Re-facing the central stretch of the original rear wall, no wall changes.
	# It covers the back portion of the former fabricated window, not a door.
	var boards:=["oak","oak_warm","oak_dark","oak"]
	for i in range(15):
		var x:=-6.35+float(i)*0.54
		form(b,boards[(i*7)%4],Vector3(x,1.86,-8.626),Vector3(0.538,3.70,0.034))
		form(b,"oak_heavy",Vector3(x-0.236,1.78,-8.604),Vector3(0.011,3.52,0.009))
		for mark in range(3):
			var y:=0.73+float((i*13+mark*9)%23)*0.123
			form(b,"worn" if (i+mark)%3==0 else "oak_dark",Vector3(x+0.105-0.043*float(mark),y,-8.600),Vector3(0.012,0.06+0.025*float(mark),0.008))
	form(b,"oak_heavy",Vector3(-2.55,0.15,-8.565),Vector3(8.12,0.23,0.074))
	form(b,"worn",Vector3(-2.55,0.29,-8.559),Vector3(8.13,0.051,0.075))
	flag_florida(b,-2.67,2.60)
	flag_us(b,0.52,2.43)
	# Postcards / souvenirs / folded key merch, individually anchored and tagged.
	form(b,"oak_heavy",Vector3(-4.32,1.83,-8.55),Vector3(1.31,1.58,0.095))
	form(b,"paper",Vector3(-4.32,1.84,-8.49),Vector3(1.18,1.45,0.067))
	form(b,"stamp",Vector3(-4.32,2.52,-8.44),Vector3(1.18,0.20,0.034))
	label(root,"SOUVENIRS",Vector3(-4.32,2.528,-8.418),"paper",0.00385)
	for row in range(4):
		var y:=1.22+0.28*float(row)
		for col in range(6):
			var x:=-4.79+0.19*float(col)
			var color:String=["blue","orange","green","teal","red","lime"][(row*3+col)%6]
			form(b,"stamp",Vector3(x,y+0.138,-8.439),Vector3(0.044,0.043,0.023))
			form(b,"white",Vector3(x,y+0.035,-8.433),Vector3(0.13,0.142,0.020))
			form(b,color,Vector3(x,y+0.023,-8.414),Vector3(0.098,0.080,0.017))
			form(b,"silver",Vector3(x+0.031,y-0.021,-8.400),Vector3(0.019,0.080,0.015))
	# Small wall posters, not a duplicate of the overhead advertising.
	for i in range(3):
		var x:=-1.35+0.36*float(i)
		var y:=1.69+0.075*float(i%2)
		form(b,"paper",Vector3(x,y,-8.558),Vector3(0.286,0.42,0.025))
		form(b,["orange","blue","red"][i],Vector3(x,y+0.095,-8.540),Vector3(0.220,0.122,0.018))
		for line in range(3):
			form(b,"brown_ink",Vector3(x,y-0.031-0.048*float(line),-8.537),Vector3(0.17-0.022*float(line%2),0.018,0.012))
	label(root,"LOCAL",Vector3(-1.35,1.786,-8.526),"white",0.0018)
	visuals(root,b,"WoodFlagsAndSouvenirs",0.83)

static func wine_and_store_rack(root:Node3D)->void:
	var b:Array=[]
	# Cases and bottles sit inside the original right display perimeter.
	for q in range(3):
		var z:=1.91-0.65*float(q)
		var x:=4.98
		form(b,"box",Vector3(x,0.37,z),Vector3(0.76,0.26,0.59))
		form(b,"box_cut",Vector3(x-0.375,0.488,z),Vector3(0.038,0.093,0.584))
		form(b,"box_cut",Vector3(x+0.31,0.492,z),Vector3(0.055,0.125,0.584))
		form(b,"paper",Vector3(x-0.386,0.384,z),Vector3(0.013,0.095,0.26))
		form(b,"stamp",Vector3(x-0.396,0.395,z),Vector3(0.012,0.022,0.104))
		for n in range(4):
			var zz:=z-0.195+float(n)*0.13
			var hue:="wine" if n%2==0 else "red_wine"
			form(b,hue,Vector3(x-0.22,0.557,zz),Vector3(0.131,0.174,0.114))
			form(b,hue,Vector3(x-0.22,0.678,zz),Vector3(0.065,0.100,0.069))
			form(b,"red" if n%2==0 else "sun",Vector3(x-0.22,0.73,zz),Vector3(0.081,0.034,0.076))
		if q==0:
			label(root,"WINE",Vector3(x-0.408,0.392,z),"stamp",0.00165,-PI/2.0)
	# Magazine spines/covers and pocket confectionery, on stocked existing racks.
	for i in range(6):
		var z:=-2.27+0.26*float(i)
		var color:String=["blue","purple","sun","teal","red","green"][i]
		form(b,color,Vector3(4.542,0.987,z),Vector3(0.055,0.33,0.215))
		form(b,"paper",Vector3(4.511,1.069,z),Vector3(0.012,0.055,0.174))
		form(b,"stamp",Vector3(4.507,0.992,z-0.025),Vector3(0.014,0.064,0.092))
		form(b,"white",Vector3(4.506,0.909,z),Vector3(0.013,0.026,0.143))
	for i in range(9):
		var z:=-4.83-0.105*float(i)
		form(b,["orange","red","green"][i%3],Vector3(4.548,0.935,z),Vector3(0.105,0.057,0.077))
		form(b,"paper",Vector3(4.487,0.935,z),Vector3(0.015,0.031,0.059))
	visuals(root,b,"WineCasesMagazinesAndCandy",0.76)

static func counter_stock(root:Node3D)->void:
	var b:Array=[]
	# Pallet and worn sacks fit behind the checkout face and share its hard base.
	# Nothing sticks out into the walked aisle.
	var x:=1.58
	var z:=-7.63
	form(b,"oak_heavy",Vector3(x,1.288,z),Vector3(0.67,0.07,0.76))
	for j in range(4):
		form(b,"worn",Vector3(x-0.25+0.16*float(j),1.33,z),Vector3(0.118,0.046,0.72))
	for level in range(4):
		var y:=1.44+float(level)*0.195
		var ox:=0.027*float(level%2)*(-1.0 if level>1 else 1.0)
		form(b,"bag_shadow",Vector3(x+ox,y,z),Vector3(0.65-0.040*float(level),0.18,0.56))
		form(b,"bag",Vector3(x+ox,y+0.014,z-0.007),Vector3(0.60-0.040*float(level),0.17,0.58))
		form(b,"bag_light",Vector3(x+ox,y+0.056,z+0.182),Vector3(0.54-0.039*float(level),0.087,0.21))
		form(b,"stain",Vector3(x+ox-0.126,y+0.014,z+0.29),Vector3(0.20,0.039,0.008))
		for stitch in range(6):
			form(b,"paper",Vector3(x+ox-0.193+0.060*float(stitch),y-0.021,z+0.294),Vector3(0.025,0.007,0.009))
	# Checkout newspapers, coin tray and rows of small colorful purchase extras.
	for row in range(3):
		form(b,"paper",Vector3(2.86,1.313+0.020*float(row),-7.23),Vector3(0.43,0.018,0.29))
	form(b,"stamp",Vector3(2.86,1.356,-7.24),Vector3(0.33,0.008,0.037))
	form(b,"box_cut",Vector3(4.32,1.307,-7.38),Vector3(0.43,0.045,0.54))
	for i in range(4):
		var zz:=-7.57+0.117*float(i)
		form(b,["orange","teal","red","green"][i],Vector3(4.32,1.390,zz),Vector3(0.29,0.124,0.089))
		form(b,"paper",Vector3(4.32,1.405,zz+0.049),Vector3(0.24,0.047,0.018))
	form(b,"stamp",Vector3(3.41,1.306,-7.14),Vector3(0.23,0.035,0.18))
	visuals(root,b,"SackPalletAndCheckoutStock",0.87)

static func apply(g:Node3D)->void:
	var root:=Node3D.new()
	root.name="ShopReferenceProps"
	g.add_child(root)
	mats_and_cooler_labels(root)
	wood_and_souvenirs(root)
	wine_and_store_rack(root)
	counter_stock(root)
	preload("res://levels/photo_interior_props.gd").apply(root)
