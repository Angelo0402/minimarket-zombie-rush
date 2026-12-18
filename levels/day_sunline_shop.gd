extends Node3D
## Traversable daylight shop. No commerce or context prompts are implied.

const INK := {
	"bone":"#e0d6b7","putty":"#bfb39b","oyster":"#d1c8ab","edge":"#978d7b",
	"seam":"#aea391","grain":"#998e74","mat":"#3e4542","rib":"#515a55",
	"metal":"#a8b1a9","case":"#2e3e3e","teal":"#2d766e","oak":"#8a6340",
	"wood":"#694831","cream":"#f0dfab","orange":"#c87340","navy":"#365a70",
	"lemon":"#dabb55","red":"#9e4540","blue":"#438991","green":"#6e8b56",
	"plum":"#835c7e","ivory":"#ecdfba","brown":"#724b36","tin":"#bdc5bf",
	"light":"#fff0cf","ice":"#cdf3ee","black":"#24312e","label":"#e4cd9c"
}
const PACKS:Array[String]=["orange","lemon","red","blue","green","plum","ivory","brown"]

var game:Node3D
var roof:Node3D
var fittings:Node3D
var ceiling_lights:Array[OmniLight3D]=[]
var cutaway:=false

static func install(g:Node3D,station:Node3D,cover:Node3D)->void:
	var script:Script=load("res://levels/day_sunline_shop.gd")
	var shop:Node3D=script.new()
	shop.name="SunlineShopInterior"
	station.add_child(shop)
	shop.configure(g,cover)

func configure(g:Node3D,cover:Node3D)->void:
	game=g
	roof=cover
	fittings=Node3D.new()
	fittings.name="SunlineFluorescents"
	add_child(fittings)
	var tiles:Array=[]
	var structures:Array=[]
	var products:Array=[]
	var practical:Array=[]
	build_floor(tiles)
	build_fittings(structures,products,practical)
	batch(self,tiles,"WornBeigeFloor",false)
	batch(self,structures,"ShopFurniture",true)
	batch(self,products,"LabeledMerchandise",false)
	batch(self,practical,"CoolerAndRegisterGlow",false,true)
	var panels:Array=[]
	for x:float in [7.75,11.24,15.04,18.62]:
		for z:float in [85.1,90.2]:
			put(panels,"metal",Vector3(x,3.02,z),Vector3(1.88,0.09,0.24))
			put(panels,"light",Vector3(x,2.966,z),Vector3(1.68,0.052,0.168))
	batch(fittings,panels,"FluorescentStrips",false,true)
	for at:Vector3 in [Vector3(9.0,2.67,85.2),Vector3(15.1,2.67,89.2),Vector3(17.2,2.54,86.7)]:
		var lamp:=OmniLight3D.new()
		lamp.position=at
		lamp.omni_range=5.65
		lamp.light_color=Color("#ffe3bd") if at.x<16.0 else Color("#bbf2ed")
		lamp.light_energy=0.54 if at.x<16.0 else 0.41
		add_child(lamp)
		ceiling_lights.append(lamp)
	refresh_cutaway()

func _process(_dt:float)->void:
	refresh_cutaway()

func refresh_cutaway()->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	var p:Vector3=game.player.position
	var doorway:bool=absf(p.x-11.30)<2.10 and p.z>81.48
	var inside:bool=p.x>3.45 and p.x<21.55 and p.z>81.95 and p.z<94.15
	var next:bool=game.top_down and (inside or (doorway and p.z<82.10))
	if next!=cutaway:
		cutaway=next
		roof.visible=not cutaway
		fittings.visible=not cutaway

static func put(data:Array,key:String,p:Vector3,s:Vector3,yaw:=0.0)->void:
	data.append([Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(s),p),Color(INK[key])])

static func batch(root:Node3D,data:Array,label_text:String,shadows:bool,glow:=false)->void:
	var mm:=MultiMesh.new()
	mm.mesh=BoxMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.instance_count=data.size()
	for i:int in range(data.size()):
		mm.set_instance_transform(i,data[i][0])
		mm.set_instance_color(i,data[i][1])
	var surface:=StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo=true
	surface.vertex_color_is_srgb=true
	surface.roughness=0.79
	if glow:
		surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh:=MultiMeshInstance3D.new()
	mesh.name=label_text
	mesh.multimesh=mm
	mesh.material_override=surface
	if not shadows:
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)

static func glass(root:Node3D,p:Vector3,s:Vector3,tint:Color,alpha:float)->void:
	var mesh:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=s
	mesh.mesh=box
	mesh.position=p
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color(tint.r,tint.g,tint.b,alpha)
	surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.roughness=0.30
	mesh.material_override=surface
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)

func place_sign(text:String,at:Vector3,size:float,turn:=PI)->void:
	var n:=Label3D.new()
	n.text=text
	n.position=at
	n.rotation.y=turn
	n.pixel_size=size
	n.font_size=44
	n.outline_size=0
	n.modulate=Color("#fff5db")
	add_child(n)

func cover(p:Vector3,s:Vector3)->void:
	game.map_boxes.append(AABB(p-s*0.5,s))

func build_floor(b:Array)->void:
	put(b,"seam",Vector3(12.5,0.013,88.08),Vector3(17.74,0.047,11.80))
	for iz:int in range(15):
		for ix:int in range(22):
			var p:=Vector3(4.08+float(ix)*0.801,0.043,82.49+float(iz)*0.785)
			var color:String=["bone","putty","oyster","bone","edge"][(ix*79+iz*47+ix*iz*11)%5]
			put(b,color,p,Vector3(0.791,0.018,0.775))
			if (ix*11+iz*29)%13<3:
				var q:=p+Vector3(0.16-float(iz%4)*0.10,0.011,0.19-float(ix%4)*0.1)
				put(b,"grain",q,Vector3(0.26+float(iz%3)*0.055,0.006,0.019),float(ix+iz)*1.21)
	for xz:Vector2 in [Vector2(11.3,83.03),Vector2(18.81,88.37)]:
		var size:=Vector2(3.21,1.33) if xz.x<15.0 else Vector2(1.08,5.2)
		put(b,"mat",Vector3(xz.x,0.060,xz.y),Vector3(size.x,0.025,size.y))
		for i:int in range(int(size.y/0.11)):
			put(b,"rib",Vector3(xz.x,0.076,xz.y-size.y*0.49+float(i)*0.11),Vector3(size.x*0.955,0.010,0.025))

func build_fittings(s:Array,p:Array,l:Array)->void:
	# Main axis on the entry, with off-axis aisles and real fixture cover.
	shelf(s,p,Vector3(7.5,0,86.65),3.0,2,"SERVICE ESSENTIALS")
	shelf(s,p,Vector3(14.55,0,88.15),4.15,0,"TRAVEL SNACKS")
	shelf(s,p,Vector3(14.55,0,91.18),1.10,3,"GEAR")
	# Chill case fronts look toward the center aisle (world -X).
	for index:int in range(3):
		var z:=85.04+float(index)*2.60
		var cx:=20.35
		put(s,"case",Vector3(cx+0.47,1.11,z),Vector3(0.19,2.22,2.38))
		put(s,"metal",Vector3(cx,0.13,z),Vector3(1.14,0.25,2.49))
		put(s,"teal",Vector3(cx,2.18,z),Vector3(1.15,0.28,2.48))
		for edge:float in [-1.18,0.0,1.18]:
			put(s,"metal",Vector3(cx-0.54,1.15,z+edge),Vector3(0.055,1.93,0.047))
			put(l,"ice",Vector3(cx-0.49,1.15,z+edge+0.045),Vector3(0.033,1.72,0.026))
		for row:int in range(4):
			var y:=0.28+float(row)*0.45
			put(s,"metal",Vector3(cx,y,z),Vector3(1.07,0.065,2.42))
			for i:int in range(10):
				var q:=z-0.99+float(i)*0.22
				pack(p,Vector3(cx-0.14,y+0.041,q),Vector3(0.23,0.26+float((i+row)%3)*0.025,0.14),PACKS[(i+row+index*2)%PACKS.size()],(i+row)%2==0,-1)
		glass(self,Vector3(cx-0.562,1.15,z-0.58),Vector3(0.04,1.83,1.12),Color("#81ccc5"),0.12)
		glass(self,Vector3(cx-0.562,1.15,z+0.58),Vector3(0.04,1.83,1.12),Color("#81ccc5"),0.12)
		place_sign(["COLD DRINKS","CHILLED WATER","SUNLINE TO GO"][index],Vector3(cx-0.586,2.174,z),0.0045,-PI*0.5)
		cover(Vector3(cx,1.12,z),Vector3(1.16,2.25,2.48))
	# Cashier nook with no action prompt: stationary set dressing only.
	put(s,"teal",Vector3(7.38,0.56,91.21),Vector3(5.16,1.06,1.20))
	put(s,"oak",Vector3(7.38,1.11,91.21),Vector3(5.28,0.14,1.34))
	put(s,"cream",Vector3(7.38,0.83,90.59),Vector3(5.12,0.099,0.055))
	put(s,"case",Vector3(6.62,1.26,91.09),Vector3(0.64,0.18,0.49))
	put(s,"black",Vector3(6.68,1.57,91.10),Vector3(0.57,0.33,0.12))
	put(l,"ice",Vector3(6.68,1.60,91.025),Vector3(0.45,0.20,0.023))
	put(p,"ivory",Vector3(6.88,1.27,90.86),Vector3(0.18,0.021,0.24))
	for i:int in range(6):
		pack(p,Vector3(8.0+float(i)*0.25,1.19,91.4),Vector3(0.19,0.16,0.24),PACKS[i],false,0)
	put(s,"wood",Vector3(7.58,2.07,93.74),Vector3(4.84,1.33,0.16))
	put(s,"teal",Vector3(7.58,2.47,93.62),Vector3(4.55,0.37,0.12))
	place_sign("CHECKOUT  /  SUNLINE MARKET",Vector3(7.58,2.47,93.539),0.0054)
	put(s,"bone",Vector3(7.58,2.03,93.625),Vector3(3.98,0.43,0.063))
	for i:int in range(4):
		put(p,PACKS[i],Vector3(6.11+float(i)*0.96,2.03,93.58),Vector3(0.70,0.22,0.025))
	for j:int in range(2):
		var x:=17.05+float(j)*0.88
		put(s,"oak",Vector3(x,0.25,93.04),Vector3(0.72,0.47,0.73))
		put(s,"bone",Vector3(x,0.31,92.659),Vector3(0.26,0.105,0.024))
		put(s,"navy",Vector3(x,0.51,93.04),Vector3(0.66,0.10,0.66))
		cover(Vector3(x,0.26,93.04),Vector3(0.72,0.53,0.73))
	cover(Vector3(7.38,0.60,91.21),Vector3(5.27,1.20,1.34))

func shelf(s:Array,p:Array,at:Vector3,length:float,seed:int,name_text:String)->void:
	var d:=Vector3(1.16,1.88,length)
	var long_front:=length>1.5
	put(s,"teal",at+Vector3(0,1.72,0),Vector3(1.17,0.25,length))
	put(s,"edge",at+Vector3(0,0.15,0),Vector3(1.21,0.25,length))
	put(s,"case",at+Vector3(0,0.93,0),Vector3(0.11,1.49,length))
	for z:float in [-length*0.49,length*0.49]:
		put(s,"metal",at+Vector3(0.48,0.91,z),Vector3(0.079,1.79,0.08))
		put(s,"metal",at+Vector3(-0.48,0.91,z),Vector3(0.079,1.79,0.08))
	place_sign(name_text,at+Vector3(0,1.72,-length*0.5-0.012),0.00368 if long_front else 0.0051)
	for row:int in range(4):
		var y:=0.26+float(row)*0.37
		put(s,"metal",at+Vector3(0,y,0),Vector3(1.17,0.075,length))
		for direction:int in [-1,1]:
			for idx:int in range(int(length/0.25)-1):
				var point:=at+Vector3(float(direction)*0.32,y+0.045,-length*0.5+0.21+float(idx)*0.248)
				var chosen:String=PACKS[(seed+row*2+int(idx/2)+direction+PACKS.size())%PACKS.size()]
				var size:=Vector3(0.16+float((idx+row)%2)*0.08,0.20+float((seed+idx+row)%3)*0.030,0.155+float((seed+idx)%2)*0.035)
				pack(p,point,size,chosen,(idx+row+seed)%5==0,direction)
				put(p,"cream",point+Vector3(float(direction)*0.255,-0.038,0.0),Vector3(0.014,0.031,0.090))
	cover(at+Vector3(0,0.94,0),d)

func pack(b:Array,p:Vector3,dim:Vector3,skin:String,bottle:bool,face:int)->void:
	# Distinct package profiles and color bands are actual geometry, not
	# empty decorative shelving or temperature-equivalent repeat filler.
	put(b,skin,p+Vector3.UP*dim.y*0.5,dim)
	if bottle:
		put(b,skin,p+Vector3.UP*(dim.y+0.036),Vector3(dim.x*0.57,0.073,dim.z*0.58))
		put(b,"tin",p+Vector3.UP*(dim.y+0.083),Vector3(dim.x*0.54,0.035,dim.z*0.53))
	else:
		put(b,"tin" if dim.y<0.21 else skin,p+Vector3.UP*dim.y,Vector3(dim.x*0.96,0.030,dim.z*0.94))
	if face!=0:
		put(b,"label",p+Vector3(float(face)*(dim.x*0.5+0.008),dim.y*0.52,0.0),Vector3(0.016,dim.y*0.29,dim.z*0.82))
		put(b,skin,p+Vector3(float(face)*(dim.x*0.5+0.017),dim.y*0.52,0.0),Vector3(0.009,dim.y*0.12,dim.z*0.44))
	else:
		put(b,"label",p+Vector3(0.0,dim.y*0.49,-dim.z*0.5-0.008),Vector3(dim.x*0.87,dim.y*0.29,0.015))
