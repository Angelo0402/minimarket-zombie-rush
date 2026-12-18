extends RefCounted
## D1 northward pocket: an uninterrupted route, detached scenery and real cover.
const ASPHALT:=preload("res://levels/day_gas_asphalt.gdshader")
const A:=preload("res://levels/day_arcadia.gd")

static func build(g:Node3D)->void:
	var r:=Node3D.new()
	r.name="DayRiverfront"
	g.add_child(r)
	var b:Dictionary={}
	# Downtown paving ends at 194.025. A slightly lower overlap conceals that seam.
	var asphalt:=ShaderMaterial.new()
	asphalt.shader=ASPHALT
	var ground:=g.box(r,Vector3(0,-0.081,214.03),Vector3(44.08,0.142,40.4),asphalt) as MeshInstance3D
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-13.85,13.85]:
		A.slab(b,"cement",Vector3(x,0.026,215.1),Vector3(16.3,0.057,38.2))
	for x in [-5.62,5.62]:
		A.slab(b,"curb",Vector3(x,0.06,214.85),Vector3(0.29,0.113,39.0))
	for i in range(16):
		var z:=196.0+i*2.35
		A.slab(b,"gold",Vector3(0,0.006,z),Vector3(.085,.012,1.32))
		for side in [-1,1]:
			A.slab(b,"cement",Vector3(side*6.6,0.058,z),Vector3(1.6,.006,.035))
	for i in range(10):
		var x:=-4.9+i*1.08
		A.slab(b,"white",Vector3(x,.007,201.0),Vector3(.54,.013,1.46))
		A.slab(b,"white",Vector3(x,.007,224.2),Vector3(.54,.013,1.29))
	for i in range(26):
		var x:=sin(i*4.81)*4.7
		var z:=198.0+fmod(i*7.38,34.0)
		A.slab(b,"patch",Vector3(x,.003,z),Vector3(.18+(i%4)*.15,.007,.33+(i%5)*.16),i*.71)
		A.slab(b,"crack",Vector3(x+.12,.008,z-.07),Vector3(.022,.002,.41),i*.49)
	_quay(g,r,b)
	_transit(g,r,b)
	_service(g,r,b)
	_wayfinding(r,b)
	_junction_wayfinding(g,r)
	A.flush(g,r,b)

static func _quay(g:Node3D,r:Node3D,b:Dictionary)->void:
	A.slab(b,"brick_a",Vector3(-19.31,.06,214.25),Vector3(4.08,.093,39.05))
	A.cover(g,b,"cement",Vector3(-21.75,.14,214.50),Vector3(.42,.28,40.1))
	A.cover(g,b,"navy",Vector3(-21.75,.87,214.50),Vector3(.10,.10,40.1))
	A.slab(b,"metal",Vector3(-21.75,.49,214.50),Vector3(.085,.075,40.1))
	for i in range(21):
		A.slab(b,"silver",Vector3(-21.75,.54,194.9+i*1.94),Vector3(.078,.83,.085))
	# Dark jade river, far shore, and striated sun catches. No animated assets.
	var water:StandardMaterial3D=g.mat(Color("#234e5e"),0.31,0.0,0.24)
	var surface:=g.box(r,Vector3(-38.1,-.30,216.8),Vector3(32.0,.10,65.0),water) as MeshInstance3D
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	A.slab(b,"cement",Vector3(-52.6,-.02,217.2),Vector3(1.1,.58,65.0))
	for i in range(27):
		var x:=-22.86-fmod(i*3.69,25.0)
		var z:=193.8+fmod(i*6.52,52.0)
		A.slab(b,"aqua" if i%5==0 else "glass",Vector3(x,-.244,z),Vector3(.68+(i%5)*.71,.007,.065+(i%3)*.07))
	for z in [201.6,212.3,224.7,231.0]:
		A.lamp_post(b,-20.4,z)
	for z in [200.0,220.1,230.8]:
		A.cover(g,b,"brown",Vector3(-19.41,.39,z),Vector3(.52,.76,1.65))
		A.slab(b,"metal",Vector3(-19.18,.40,z),Vector3(.075,.11,1.77))
		A.slab(b,"rust",Vector3(-19.63,.56,z),Vector3(.09,.08,1.55))
	A.slab(b,"navy",Vector3(-18.1,1.43,196.8),Vector3(2.4,.56,.12))
	A.label(r,Vector3(-18.1,1.43,196.72),"RIVERWALK",.011)

static func _transit(g:Node3D,r:Node3D,b:Dictionary)->void:
	# Reserved bus bay on the west side; promenade and center remain independent.
	A.vehicle(g,b,Vector3(-8.3,.06,212.65),"ivory",true,false,true)
	for i in range(7):
		A.slab(b,"ivory",Vector3(-10.43,.059,206.4+i*1.83),Vector3(.11,.009,.58))
	A.cover(g,b,"navy",Vector3(-14.86,1.25,213.75),Vector3(.18,2.43,5.65))
	for z in [211.22,213.76,216.26]:
		A.slab(b,"metal",Vector3(-14.58,1.27,z),Vector3(.20,2.42,.16))
		A.slab(b,"glass_hi",Vector3(-14.72,1.52,z+.56),Vector3(.17,1.37,.97))
	A.slab(b,"blue",Vector3(-13.63,2.53,213.75),Vector3(2.57,.25,5.92))
	A.slab(b,"ivory",Vector3(-13.53,2.36,210.80),Vector3(2.54,.32,.13))
	A.label(r,Vector3(-13.53,2.36,210.716),"RIVER TRANSIT",.009)
	A.cover(g,b,"brown",Vector3(-14.29,.29,213.7),Vector3(.61,.54,3.22))
	A.slab(b,"dark",Vector3(-13.06,1.33,210.91),Vector3(.57,1.39,.15))
	A.label(r,Vector3(-13.06,1.64,210.82),"R4",.008)

static func _service(g:Node3D,r:Node3D,b:Dictionary)->void:
	for i in range(3):
		A.cover(g,b,"cement",Vector3(17.7+i*1.32,.38,231.45),Vector3(1.06,.75,1.29))
		A.slab(b,"leaf2",Vector3(17.7+i*1.32,.81,231.45),Vector3(.82,.25,1.15))
	A.cover(g,b,"rust",Vector3(-11.35,.69,230.25),Vector3(3.10,1.29,1.73))
	A.slab(b,"dark",Vector3(-11.35,1.33,230.25),Vector3(3.18,.14,1.82))
	A.label(r,Vector3(-11.35,.9,229.36),"RIVER SERVICES",.009)
	for j in range(5):
		A.cone(b,Vector3(-7.88+j*.54,.06,228.5))
	# Rails stop actual traversal of the apron, not of the seam from Downtown.
	for x in [-16.5,0.0,16.5]:
		var width:=11.0 if absf(x)>1.0 else 22.0
		A.cover(g,b,"cement",Vector3(x,.31,234.67),Vector3(width,.62,.45))
		A.slab(b,"metal",Vector3(x,.72,234.67),Vector3(width,.09,.11))
	for pos in [Vector3(-12,.06,201),Vector3(13,.06,228),Vector3(-14,.06,226)]:
		A.tree(b,pos,false,3.6)


static func _wayfinding(r:Node3D,b:Dictionary)->void:
	# Signs face opposite approaches. The copper studs keep the return leg
	# legible from above without duplicating a HUD objective.
	for z in [198.8,228.0]:
		var x:=-16.76
		A.slab(b,"metal",Vector3(x,1.26,z),Vector3(.11,2.50,.11))
		A.slab(b,"navy",Vector3(x,2.09,z),Vector3(2.52,.37,.14))
		var north:bool=z<210.0
		A.label(r,Vector3(x,2.09,z+(-.088 if north else .088)),"R4 RIVER TRANSIT" if north else "TO DOWNTOWN",.009,Color("#f8eee0"),PI if north else 0.0)
	for i in range(17):
		A.slab(b,"gold",Vector3(-17.47,.112,198.9+i*1.84),Vector3(.11,.012,.25))

# The existing west promenade signs identify transit. These mark the main
# Downtown/Riverfront seam itself, from both approaches, without a new HUD.
static func _junction_wayfinding(g:Node3D, r:Node3D)->void:
	var junction:=Node3D.new()
	junction.name="JunctionWayfinding"
	r.add_child(junction)
	var bits:Dictionary={}
	# Cantilever from the existing curb, with no volume in the central route.
	A.slab(bits,"metal",Vector3(5.62,1.24,197.20),Vector3(0.14,2.36,0.14))
	A.slab(bits,"silver",Vector3(5.62,0.16,197.20),Vector3(0.38,0.18,0.36))
	A.slab(bits,"metal",Vector3(4.80,2.34,197.20),Vector3(1.73,0.11,0.12))
	A.slab(bits,"metal",Vector3(3.78,2.35,197.20),Vector3(3.36,0.64,0.17))
	A.slab(bits,"sign",Vector3(3.78,2.35,197.20),Vector3(3.26,0.54,0.19))
	A.slab(bits,"ivory",Vector3(3.78,2.10,197.20),Vector3(3.20,0.040,0.20))
	A.label(junction,Vector3(3.78,2.37,197.095),"↑  RIVERFRONT",0.0118,Color("#fff2d5"),PI)
	junction.get_child(-1).name="TowardRiverfront"
	A.label(junction,Vector3(3.78,2.37,197.305),"↑  DOWNTOWN",0.0118,Color("#fff2d5"),0.0)
	junction.get_child(-1).name="TowardDowntown"
	_road_stencil(junction,bits,"RiverfrontStencil","RIVERFRONT",Vector3(-2.26,0.014,195.28),1.0)
	_road_stencil(junction,bits,"DowntownStencil","DOWNTOWN",Vector3(2.17,0.014,199.23),-1.0)
	# Deliberately use visual batching rather than cover() / g.map_boxes.
	A.flush(g,junction,bits)
	orient_junction_stencils(g,bool(g.top_down))

static func orient_junction_stencils(g:Node3D,overhead:bool)->void:
	# The fixed overhead camera sees from +Z like the return shoulder view.
	# Only the outbound text needs reorienting for the opposite shoulder approach.
	var label:=g.get_node_or_null("DayRiverfront/JunctionWayfinding/RiverfrontStencil/Destination") as Label3D
	if is_instance_valid(label):
		label.basis=Basis(Vector3.UP,0.0 if overhead else PI)*Basis(Vector3.RIGHT,-PI*0.5)

static func _road_stencil(root:Node3D,bits:Dictionary,node_name:String,words:String,at:Vector3,toward_z:float)->void:
	var cue:=Node3D.new()
	cue.name=node_name
	root.add_child(cue)
	cue.position=at
	cue.set_meta("route_vector",Vector3(0,0,toward_z))
	A.slab(bits,"asphalt_edge",at,Vector3(3.61,0.011,1.18))
	A.slab(bits,"gold",at+Vector3(0,0.007,0.53),Vector3(3.47,0.004,0.031))
	A.slab(bits,"gold",at+Vector3(0,0.007,-0.53),Vector3(3.47,0.004,0.031))
	var letter:=Label3D.new()
	letter.name="Destination"
	letter.text=words
	letter.position=Vector3(0.42,0.015,0)
	letter.rotation.x=-PI*0.5
	letter.font_size=44
	letter.pixel_size=0.012
	letter.modulate=Color("#f8e3aa")
	letter.outline_size=2
	letter.outline_modulate=Color("#5c503e")
	cue.add_child(letter)
	var icon:=at+Vector3(-1.34,0.008,0)
	_route_arrow(bits,icon,toward_z)

static func _route_arrow(bits:Dictionary,icon:Vector3,toward_z:float)->void:
	var dash:=Vector3(0,0,toward_z)
	A.slab(bits,"ivory",icon-dash*0.07,Vector3(0.12,0.006,0.62))
	var tip:=icon+dash*0.39
	for side:float in [-1.0,1.0]:
		var wing:=tip+Vector3(0.25*side,0,-0.25*toward_z)
		var delta:=tip-wing
		A.slab(bits,"ivory",(tip+wing)*0.5,Vector3(0.12,0.006,delta.length()),atan2(delta.x,delta.z))
