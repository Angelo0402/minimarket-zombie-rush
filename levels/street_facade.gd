extends RefCounted
# Static visual overlays. No g.box(g,...) calls, physics, map_boxes, lamps or scripts per fixture.
const SURF:=[
	Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),
	Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)
]
const FACES:=[
	[5,4,7,6], [0,1,2,3], [1,5,6,2], [4,0,3,7], [3,2,6,7], [4,5,1,0]
]
const NORMALS:=[Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN]

var solid:=SurfaceTool.new()
var glass:=SurfaceTool.new()
var host:Node3D
var concrete:=Color("#687080")
var charcoal:=Color("#263044")
var steel:=Color("#47566a")
var sill:=Color("#8292a2")
var seam:=Color("#525c6d")
var cream:=Color("#d0c4ab")
var orange:=Color("#b76a4c")
var warm_paper:=Color("#d9ab7a")
var faded_teal:=Color("#6bc0c1")
var glass_blue:=Color("#347992")
var glass_dark:=Color("#245870")
var blue_line:=Color("#488ea3")

func block(local:Vector3, dim:Vector3, color:Color, origin:=Vector3.ZERO, yaw:=0.0, glazed:=false, tilt:=0.0)->void:
	var stream:=glass if glazed else solid
	var facing:=Basis(Vector3.UP,yaw)
	var shape:=facing*Basis(Vector3.BACK, tilt)
	var at:=origin+facing*local
	var half:=dim*0.5
	for face in range(6):
		var indexes:Array=FACES[face]
		var normal:Vector3=shape*NORMALS[face]
		for i in [0,1,2,0,2,3]:
			stream.set_normal(normal)
			stream.set_color(color)
			stream.add_vertex(at+shape*(SURF[indexes[i]]*half))

func market_window(cx:float, door_z:float, side:float)->void:
	var o:=Vector3(cx,1.48,door_z+0.212)
	# Center pane is broken/open (real entry hole between the mullions,
	# Angelo 2026-12-20); only the side panes keep glass/shelves/lines.
	for pane in [-1.415,1.415]:
		block(Vector3(pane,0,0),Vector3(1.37,1.37,0.029),glass_blue,o,0.0,true)
	# Glass shards clinging to the mullions of the open pane.
	block(Vector3(-0.64,0.52,0.01),Vector3(0.10,0.34,0.02),glass_blue,o,0.0,true)
	block(Vector3(0.65,-0.48,0.01),Vector3(0.09,0.28,0.02),glass_blue,o,0.0,true)
	block(Vector3(-0.30,0.66,0.01),Vector3(0.42,0.09,0.02),glass_blue,o,0.0,true)
	for edge in [-1.0,1.0]:
		block(Vector3(0,edge*0.73,0.034),Vector3(4.33,0.115,0.127),steel,o)
		block(Vector3(edge*2.11,0,0.035),Vector3(0.123,1.51,0.132),charcoal,o)
	for x in [-0.72,0.73]:
		block(Vector3(x,0,0.043),Vector3(0.075,1.36,0.102),steel,o)
	block(Vector3(0,-0.74,0.14),Vector3(4.46,0.085,0.127),sill,o)
	for pane in [-1.415,1.415]:
		block(Vector3(pane,0.24,0.024),Vector3(1.37,0.040,0.024),blue_line,o,0.0,true)
	block(Vector3(-1.415,0.49,0.025),Vector3(1.20,0.067,0.029),blue_line,o,0.0,true)
	block(Vector3(1.63,0.37,0.029),Vector3(0.45,0.053,0.028),blue_line,o,0.0,true)
	for shelf_y in [-0.35,-0.01]:
		for pane in [-1.415,1.415]:
			block(Vector3(pane,shelf_y,0.018),Vector3(1.30,0.043,0.020),glass_dark,o)
		for i in range(8):
			var x:=-1.74+0.46*float(i)
			if absf(x)<0.85:
				continue # nothing floats in the open entry pane
			var h:=0.12+0.044*float((i+2)%3)
			var tone:Color=[Color("#ad9f75"),Color("#78958d"),Color("#8d8271"),Color("#5d828a")][i%4]
			block(Vector3(x,shelf_y+h*0.5,0.025),Vector3(0.14,h,0.019),tone,o)
	var band:=faded_teal if side<0 else warm_paper
	block(Vector3(1.54,-0.32,0.044),Vector3(0.59,0.37,0.025),band,o)
	block(Vector3(1.54,-0.24,0.062),Vector3(0.38,0.028,0.010),charcoal,o)
	block(Vector3(1.49,-0.38,0.063),Vector3(0.26,0.022,0.010),steel,o)
	block(Vector3(1.64,-0.44,0.063),Vector3(0.16,0.018,0.010),steel,o)

	if side>0:
		coffee_notice(o)

func coffee_notice(o:Vector3)->void:
	# Weathered coffee advertisement on the side pane; center pane is the
	# open zombie entry, nothing adhered across it.
	var p:=o+Vector3(-1.415,0.17,0.106)
	var ink:=Color("#543c37")
	var paper:=Color("#f1c985")
	block(Vector3.ZERO,Vector3(1.18,0.70,0.012),paper,p)
	block(Vector3(0,0.304,0.009),Vector3(1.13,0.064,0.008),orange,p)
	block(Vector3(-0.40,-0.08,0.011),Vector3(0.18,0.16,0.008),ink,p)
	block(Vector3(-0.29,-0.06,0.011),Vector3(0.06,0.10,0.008),ink,p)
	block(Vector3(-0.289,-0.059,0.017),Vector3(0.026,0.052,0.008),paper,p)
	block(Vector3(-0.395,-0.184,0.011),Vector3(0.24,0.026,0.008),ink,p)
	for k in range(3):
		block(Vector3(-0.45+k*0.051,0.055,0.011),Vector3(0.012,0.057,0.008),ink,p,0.0,false,0.32)
	var c:=["111","100","100","100","111"]
	var f:=["111","100","110","100","100"]
	var e:=["111","100","110","100","111"]
	var title:=[c,["111","101","101","101","111"],f,f,e,e]
	for letter in range(title.size()):
		for row in range(5):
			for col in range(3):
				if title[letter][row][col]=="1":
					block(Vector3(-0.49+(letter*4+col)*0.042,0.239-row*0.031,0.013),Vector3(0.043,0.032,0.008),ink,p)
	for line in range(3):
		block(Vector3(0.17,-0.038-line*0.052,0.012),Vector3(0.46-line*0.071,0.019,0.008),ink,p)
	for n in range(9):
		block(Vector3(-0.55+n*0.128,-0.317+sin(n*3.3)*0.011,0.011),Vector3(0.041,0.025,0.009),cream,p)

func shop_bay(x:float, z:float)->void:
	var o:=Vector3(x,1.83,z+0.047)
	block(Vector3.ZERO,Vector3(1.51,1.09,0.024),glass_dark,o,0.0,true)
	for edge in [-1.0,1.0]:
		block(Vector3(edge*0.81,0,0.023),Vector3(0.093,1.27,0.092),charcoal,o)
		block(Vector3(0,edge*0.59,0.023),Vector3(1.68,0.097,0.097),steel,o)
	block(Vector3(0,-0.57,0.099),Vector3(1.72,0.09,0.165),sill,o)
	block(Vector3(0,0,0.039),Vector3(0.075,1.10,0.076),steel,o)
	block(Vector3(-0.34,0.29,0.021),Vector3(0.54,0.045,0.019),blue_line,o,0.0,true)

func service_shutter()->void:
	var o:=Vector3(-23.08,1.25,25.05)
	var rot:=PI*0.5
	var width:=2.29
	block(Vector3(0,0,0),Vector3(width,2.23,0.055),charcoal,o,rot)
	for n in range(10):
		var y:=-0.96+float(n)*0.211
		var tone:=Color("#646a70") if n%2==0 else Color("#545962")
		block(Vector3(0,y,0.049),Vector3(width-0.15,0.168,0.037),tone,o,rot)
	for side in [-1.0,1.0]:
		block(Vector3(side*1.19,-0.02,0.093),Vector3(0.13,2.30,0.129),steel,o,rot)
	block(Vector3(0,1.18,0.10),Vector3(2.49,0.24,0.19),steel,o,rot)
	block(Vector3(0,1.17,0.208),Vector3(1.27,0.086,0.014),orange,o,rot)
	block(Vector3(0,-0.76,0.092),Vector3(0.38,0.072,0.045),charcoal,o,rot)

func board_and_utilities()->void:
	var rot:=PI*0.5
	var o:=Vector3(-23.045,1.83,17.0)
	block(Vector3(0,0,0),Vector3(1.88,0.81,0.035),Color("#625049"),o,rot)
	for n in range(4):
		var y:=-0.33+float(n)*0.21
		var wood:Color=[Color("#977b60"),Color("#8e6b54"),Color("#806754"),Color("#a28166")][n]
		block(Vector3(0,y,0.038),Vector3(1.91,0.185,0.037),wood,o,rot)
	block(Vector3(0,0,0.078),Vector3(1.99,0.078,0.022),Color("#5c483d"),o,rot, false,-0.32)
	var u:=Vector3(-23.11,1.73,20.03)
	block(Vector3(0,-0.09,0.033),Vector3(0.53,0.70,0.080),steel,u,rot)
	block(Vector3(0,-0.09,0.078),Vector3(0.42,0.58,0.029),Color("#8c928c"),u,rot)
	block(Vector3(0.185,-0.062,0.103),Vector3(0.059,0.21,0.025),charcoal,u,rot)
	block(Vector3(-0.42,0.33,0.039),Vector3(0.061,1.62,0.042),steel,u,rot)
	block(Vector3(-0.23,-0.34,0.039),Vector3(0.32,0.046,0.046),steel,u,rot)
	var post:=Vector3(-23.081,1.37,20.88)
	block(Vector3(0,0,0),Vector3(0.58,0.72,0.014),Color("#a09376"),post,rot)
	block(Vector3(0,0.21,0.014),Vector3(0.42,0.13,0.013),orange,post,rot)
	block(Vector3(0,-0.043,0.014),Vector3(0.36,0.033,0.013),charcoal,post,rot)
	block(Vector3(-0.05,-0.184,0.014),Vector3(0.25,0.029,0.013),steel,post,rot)

func build(game:Node3D)->void:
	if game.district!=1 or game.has_node("StreetFacadeDressing"):
		return
	host=Node3D.new()
	host.name="StreetFacadeDressing"
	game.add_child(host)
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z:float=game.DOOR_Z
	for sign in [-1.0,1.0]:
		market_window(3.9*sign,z,sign)
		var middle:float=sign*4.36
		block(Vector3(middle,0.39,z+0.129),Vector3(5.71,0.11,0.043),seam)
		block(Vector3(middle,0.68,z+0.144),Vector3(5.71,0.078,0.076),steel)
		block(Vector3(middle,2.55,z+0.131),Vector3(5.68,0.07,0.065),concrete)
		block(Vector3(middle,3.68,z+0.119),Vector3(5.69,0.09,0.053),steel)
		for j in range(4):
			var x:float=sign*(1.98+1.58*float(j))
			block(Vector3(x,0.20,z+0.13),Vector3(0.032,0.33,0.031),seam)
			block(Vector3(x,2.86,z+0.132),Vector3(0.029,0.54,0.032),seam)
		if game.wave_mode:
			for j in range(3):
				shop_bay(sign*(8.95+2.22*float(j)),9.17)
			block(Vector3(sign*11.32,0.68,8.872),Vector3(7.70,0.098,0.081),steel)
			block(Vector3(sign*11.32,2.59,8.872),Vector3(7.70,0.098,0.081),concrete)
			for j in range(3):
				var x:float=sign*(8.10+2.95*float(j))
				block(Vector3(x,0.30,8.87),Vector3(0.045,0.58,0.067),seam)
	if game.wave_mode:
		board_and_utilities()
		service_shutter()
		parking_ticket_bay()
	front_age(z)
	front_lived_in(z)
	var metal_finish:=StandardMaterial3D.new()
	metal_finish.vertex_color_use_as_albedo=true
	metal_finish.roughness=0.80
	var window_finish:=StandardMaterial3D.new()
	window_finish.vertex_color_use_as_albedo=true
	window_finish.roughness=0.34
	window_finish.metallic=0.12
	window_finish.emission_enabled=true
	window_finish.emission=Color("#32637c")
	window_finish.emission_energy_multiplier=0.18
	install_mesh(solid,metal_finish,"FacadeRelief")
	install_mesh(glass,window_finish,"WindowPanes")

func install_mesh(geometry:SurfaceTool, material:Material, name:String)->void:
	geometry.set_material(material)
	var inst:=MeshInstance3D.new()
	inst.name=name
	inst.mesh=geometry.commit()
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(inst)

func front_age(door:float)->void:
	# Same existing two geometry streams. Every near-ground piece is a thin inlay.
	for side in [-1.0,1.0]:
		var sign:float=side
		for n in range(11):
			var x:=sign*(1.62+n*0.61)
			block(Vector3(x,0.008,11.63),Vector3(0.023,0.013,0.26),seam)
			block(Vector3(x+0.064,0.008,11.52),Vector3(0.18,0.013,0.014),sill,Vector3.ZERO,0.14)
		for n in range(26):
			var x:=sign*(2.45+absf(sin(n*7.221))*5.98)
			var z:=12.3+absf(cos(n*5.61))*4.05
			var color:Color=Color("#686459") if n%3==0 else Color("#454752")
			block(Vector3(x,0.014,z),Vector3(0.18+(n%5)*0.18,0.002,0.010+(n%3)*0.013),color,Vector3.ZERO,n*1.72)
		# Foil/paper litter follows the storefront curb away from the doorway.
		for n in range(7):
			var x:=sign*(3.12+n*0.72)
			var z:=11.76+sin(n*2.13)*0.21
			block(Vector3(x,0.018,z),Vector3(0.08+n*0.008,0.004,0.055),warm_paper if n%3==0 else steel,Vector3.ZERO,n*1.4)
		var wx:=sign*4.26
		block(Vector3(wx,2.76,door+0.177),Vector3(2.47,0.27,0.062),charcoal)
		block(Vector3(wx,2.76,door+0.215),Vector3(2.35,0.205,0.013),faded_teal if sign<0 else warm_paper)
		var label:=Label3D.new()
		label.position=Vector3(wx,2.76,door+0.228)
		label.text="COLD DRINKS" if sign<0 else "LOCAL GOODS"
		label.font_size=38
		label.pixel_size=0.0043
		label.outline_size=0
		label.modulate=Color("#273044")
		host.add_child(label)
		# Painted splashes and misaligned masonry seams between existing bands.
		for j in range(13):
			var x:=sign*(1.56+j*0.41)
			var y:=0.19+(j%3)*0.10
			block(Vector3(x,y,door+0.132),Vector3(0.025,0.17+(j%4)*0.04,0.016),seam)

func front_lived_in(door:float)->void:
	# Planter hugs solid end wall; silhouette and lane remain clear.
	var planter:=Vector3(6.48,0.28,door+0.30)
	block(planter,Vector3(1.35,0.51,0.48),charcoal)
	block(planter+Vector3(0,0.27,0),Vector3(1.43,0.095,0.52),steel)
	block(planter+Vector3(0,0.322,0),Vector3(1.28,0.02,0.41),Color("#463a2e"))
	for i in range(12):
		var v:=Vector3(-0.57+i*0.105,0.41+(i%4)*0.072,cos(i*5.17)*0.10)
		var shade:Color=Color("#8f9a57") if i%3==0 else Color("#576f4c")
		block(planter+v,Vector3(0.19,0.21+(i%4)*0.045,0.18),shade,Vector3.ZERO,i*0.82,false,0.19)
	# Inbound delivery cart placed flush with the opposite solid window base.
	var cart:=Vector3(-5.78,0,door+0.37)
	block(cart+Vector3(0,0.16,0),Vector3(1.20,0.088,0.56),steel)
	for x in [-0.45,0.45]:
		block(cart+Vector3(x,0.065,0.14),Vector3(0.15,0.13,0.13),charcoal)
	for i in range(3):
		var t:=Vector3(-0.35+i*0.34,0.35+(0.08 if i==1 else 0.0),0)
		block(cart+t,Vector3(0.31,0.31,0.43),warm_paper.darkened(0.15+i*0.075))
		block(cart+t+Vector3(0,0.048,0.224),Vector3(0.149,0.075,0.012),cream)
	block(cart+Vector3(-0.56,0.45,-0.15),Vector3(0.05,0.57,0.06),sill)
	block(cart+Vector3(-0.56,0.73,-0.025),Vector3(0.056,0.055,0.29),sill)
	# Mounted notices on the side of the actual entrance, not a fake interactable.
	var board:=Vector3(1.69,1.52,door+0.174)
	block(board,Vector3(0.35,0.80,0.040),charcoal)
	for i in range(3):
		block(board+Vector3(0,0.24-i*0.24,0.029),Vector3(0.24,0.16,0.015),[cream,faded_teal,warm_paper][i],Vector3.ZERO,0.0,false,(i-1)*0.10)
		for j in range(3):
			block(board+Vector3(0,0.27-i*0.24-j*0.028,0.04),Vector3(0.16,0.009,0.008),seam)

func parking_ticket_bay()->void:
	# The abandoned attendant window below PARKING: one fixture, batched into
	# the existing solid stream. Keep the original main label and path clear.
	var o:=Vector3(8.95,1.83,9.21)
	block(Vector3.ZERO,Vector3(1.53,1.07,0.024),charcoal,o)
	block(Vector3(0,0.41,0.022),Vector3(1.46,0.17,0.017),steel,o)
	block(Vector3(0,0.40,0.038),Vector3(1.34,0.105,0.015),faded_teal.darkened(0.1),o)
	for n in range(6):
		var row:float=-0.40+n*0.113
		block(Vector3(-0.11,row,0.027),Vector3(1.20,0.100,0.032),[Color("#826c55"), Color("#9a795c"), Color("#716956")][n%3],o)
		block(Vector3(-0.31,row+0.018,0.046),Vector3(0.68,0.013,0.010),Color("#635345"),o)
		for x in [-0.62,0.44]:
			block(Vector3(x,row,0.051),Vector3(0.024,0.025,0.012),charcoal,o)
	# Ticket refund notice, a dog-eared corner, and a tiny right-side reader.
	block(Vector3(0.40,-0.083,0.061),Vector3(0.36,0.42,0.017),cream,o,0.0,false,-0.075)
	block(Vector3(0.40,0.032,0.072),Vector3(0.252,0.065,0.010),orange,o,0.0,false,-0.075)
	for n in range(3):
		block(Vector3(0.39,-0.033-n*0.067,0.071),Vector3(0.21,0.014,0.010),steel,o,0.0,false,-0.075)
	block(Vector3(0.87,-0.39,0.044),Vector3(0.16,0.24,0.026),steel,o)
	block(Vector3(0.87,-0.36,0.061),Vector3(0.09,0.072,0.014),faded_teal,o)
	# Worn lower fascia, not a floor decal or new floor geometry.
	block(Vector3(0,-1.42,-0.26),Vector3(1.71,0.21,0.023),seam,o)
	for n in range(10):
		var x:float=-0.75+n*0.164
		var y:float=-1.40+sin(n*2.14)*0.065
		block(Vector3(x,y,-0.242),Vector3(0.084,0.028,0.021),Color("#827772") if n%3==0 else charcoal,o)
