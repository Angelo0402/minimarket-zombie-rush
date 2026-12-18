extends Node3D
## Riverfront: original, opt-in pharmacy shell and dressed interior.
var game:Node3D
var roof:Node3D
var fixtures:Node3D
var batches:Dictionary={}
var cover: Array[AABB] = []

static func build(g:Node3D)->Node3D:
	var pharmacy:Node3D=load("res://levels/riverfront_pharmacy.gd").new()
	pharmacy.name="RiverfrontPharmacy"
	g.add_child(pharmacy)
	pharmacy.configure(g)
	return pharmacy

func solid(p:Vector3,s:Vector3)->void:
	var volume:=AABB(p-s*0.5,s)
	cover.append(volume)
	game.map_boxes.append(volume)

func put(group:String,c:String,p:Vector3,s:Vector3,yaw:=0.0)->void:
	if not batches.has(group):
		batches[group]=[]
	batches[group].append([Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(s),p),Color(c)])

func build_batch(parent:Node3D, key:String, gloss:=false, light:=false)->void:
	var instances:Array=batches[key]
	var mm:=MultiMesh.new()
	mm.mesh=BoxMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.instance_count=instances.size()
	for i:int in range(instances.size()):
		mm.set_instance_transform(i,instances[i][0])
		mm.set_instance_color(i,instances[i][1])
	var surface:=StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo=true
	surface.vertex_color_is_srgb=true
	surface.roughness=0.36 if gloss else 0.79
	if light:
		surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var out:=MultiMeshInstance3D.new()
	out.name=key
	out.multimesh=mm
	out.material_override=surface
	if key not in ["Shell","Canopy"]:
		out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)

func place_sign(text:String,p:Vector3,scale_px:float,c:String,turn:=PI)->void:
	var n:=Label3D.new()
	n.text=text
	n.position=p
	n.rotation.y=turn
	n.pixel_size=scale_px
	n.font_size=48
	n.outline_size=0
	n.double_sided=false
	n.modulate=Color(c)
	add_child(n)

func wall(c:String,p:Vector3,s:Vector3)->void:
	put("Shell",c,p,s)
	solid(p,s)

func configure(g:Node3D)->void:
	game=g
	roof=Node3D.new()
	roof.name="PharmacyRoof"
	add_child(roof)
	fixtures=Node3D.new()
	fixtures.name="PharmacyCeilingFixtures"
	add_child(fixtures)
	var base:="#65645a"
	var trim:="#335d51"
	wall(base,Vector3(7.15,1.64,213.5),Vector3(0.3,3.28,17))
	wall(base,Vector3(19.85,1.64,213.5),Vector3(0.3,3.28,17))
	wall("#8a806a",Vector3(13.5,1.64,221.85),Vector3(12.4,3.28,0.3))
	wall(base,Vector3(8.87,1.64,205.12),Vector3(3.44,3.28,0.24))
	wall(base,Vector3(16.58,0.37,205.12),Vector3(6.56,0.74,0.24))
	wall(base,Vector3(16.58,2.99,205.12),Vector3(6.56,0.58,0.24))
	wall(trim,Vector3(12,2.96,205.12),Vector3(2.8,0.64,0.24))
	for x:float in [10.65,13.35,16.54,19.71]:
		wall(trim,Vector3(x,1.42,205.12),Vector3(0.12,2.84,0.26))
	# Single low-alpha overpaint on the clear display window, not through the door.
	var pane:MeshInstance3D=game.box(self,Vector3(16.54,1.72,205.12),Vector3(6.24,1.95,0.035),glass())
	pane.name="PharmacyWindow"
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	solid(Vector3(16.54,1.72,205.12),Vector3(6.24,1.95,0.10))
	put("Shell",trim,Vector3(15.2,3.13,204.90),Vector3(8.7,0.40,0.1))
	place_sign("RIVERFRONT  /  PHARMACY",Vector3(15.2,3.13,204.83),0.010,"#ffecbf")
	put("Shell","#dfcfaa",Vector3(16.5,0.48,204.98),Vector3(3.7,0.32,0.06))
	place_sign("WALK-IN  •  SUPPLIES",Vector3(16.5,0.49,204.93),0.0057,"#264943")
	put("Canopy","#404e4a",Vector3(13.5,3.35,213.5),Vector3(13,0.16,17))
	put("Canopy","#28463f",Vector3(13.5,3.56,205.1),Vector3(13,0.30,0.22))
	var colors:Array[String]=["#bfb39a","#cabea7","#a29f92","#c6baa2","#abaaa1"]
	for iz:int in range(23):
		for ix:int in range(17):
			var p:=Vector3(7.42+ix*0.752,0.045,205.35+iz*0.735)
			put("Floor",colors[(ix*13+iz*17+ix*iz)%5],p,Vector3(0.744,0.04,0.727))
			if (ix*17+iz*13)%9==0:
				put("Wear","#847c6c",p+Vector3(0.11,0.022,0.17),Vector3(0.34,0.003,0.022),(ix+iz)*0.64)
	put("Wear","#33443d",Vector3(12,0.075,206.6),Vector3(2.42,0.024,1.53))
	for i:int in range(18):
		put("Wear","#476055",Vector3(12,0.091,205.93+i*0.079),Vector3(2.35,0.008,0.015))
	# Teal-and-gold floor route is a visual waypoint, never a gameplay trigger.
	for iz:int in range(6):
		put("Wear","#52796d",Vector3(15.3,0.069,209.7+iz*1.14),Vector3(0.092,0.006,0.72))
	put("Wear","#ad8951",Vector3(16.15,0.072,215.99),Vector3(1.72,0.008,0.11))
	for angle:float in [-0.70,0.70]:
		put("Wear","#ad8951",Vector3(17.0,0.073,215.99+angle*0.25),Vector3(0.46,0.008,0.083),angle)
	for z:float in [208.4,212.0,215.7,219.35]:
		rack(8.0,z,1,"PERSONAL CARE" if z<214.0 else "EVERYDAY SUPPLIES")
	for z:float in [209.2,212.8,216.4,220.0]:
		rack(19.0,z,-1,"FIRST AID" if z==216.4 else "ESSENTIALS")
	for z:float in [211.8,215.3]:
		rack(13.0,z,1,"TRAVEL")
		rack(13.0,z,-1,"DAILY CARE")
	put("Fixtures","#31534a",Vector3(10.6,0.53,219.1),Vector3(3.18,1.06,0.86))
	solid(Vector3(10.6,0.53,219.1),Vector3(3.18,1.06,0.86))
	put("Fixtures","#ad9a72",Vector3(10.6,1.10,219.1),Vector3(3.28,0.10,0.99))
	put("Fixtures","#263a34",Vector3(10.25,1.25,219.14),Vector3(0.48,0.20,0.43))
	put("Glow","#bde4ce",Vector3(10.25,1.30,218.917),Vector3(0.27,0.045,0.008))
	put("Fixtures","#415149",Vector3(11.68,1.21,219.04),Vector3(0.23,0.13,0.26))
	put("Fixtures","#42675c",Vector3(10.6,2.42,221.65),Vector3(3.20,0.44,0.065))
	place_sign("CHECKOUT",Vector3(10.6,2.42,221.60),0.0078,"#fff1cd")
	put("Fixtures","#42675c",Vector3(17.3,2.42,221.65),Vector3(3.20,0.44,0.065))
	place_sign("CARE  /  SUPPLY",Vector3(17.3,2.42,221.60),0.0058,"#fff1cd")
	for x:float in [10.1,16.9]:
		for z:float in [209.2,214.0,219.1]:
			put("FixtureHousing","#727970",Vector3(x,3.21,z),Vector3(1.67,0.075,0.30))
			put("FixtureEmit","#ffe7bd",Vector3(x,3.15,z),Vector3(1.55,0.042,0.23))
	for p:Vector3 in [Vector3(10.3,2.8,209.1),Vector3(16.9,2.8,214.0),Vector3(11.4,2.8,219.1)]:
		var lamp:=OmniLight3D.new()
		lamp.position=p
		lamp.omni_range=7.3
		lamp.light_energy=0.59
		lamp.light_specular=0.76
		lamp.light_color=Color("#ffe6bb")
		add_child(lamp)
	for key:String in ["Shell","Floor","Wear","Fixtures","Stock","StockLabels","Glow"]:
		build_batch(self,key,key=="Floor",key=="Glow")
	build_batch(roof,"Canopy")
	build_batch(fixtures,"FixtureHousing")
	build_batch(fixtures,"FixtureEmit",false,true)

func rack(x:float,z:float,face:int,title:String)->void:
	var f:=float(face)
	var back:=Vector3(x-f*0.29,0.89,z)
	put("Fixtures","#5e7266",back,Vector3(0.11,1.78,2.64))
	solid(Vector3(x,0.84,z),Vector3(0.69,1.68,2.65))
	var colors:Array[String]=["#788e8d","#775859","#ab976a","#a5a891","#d3bb92","#8c9480","#a35e53"]
	for row:int in range(4):
		var y:=0.24+row*0.40
		put("Fixtures","#777d70",Vector3(x+f*0.055,y,z),Vector3(0.66,0.055,2.64))
		put("Fixtures","#c1b89e",Vector3(x+f*0.389,y+0.014,z),Vector3(0.018,0.053,2.58))
		for i:int in range(12):
			if (i*3+row*7+int(z*10))%17==0:
				continue
			var zz:=z-1.19+i*0.215
			var height:=0.125+float((i+row*2)%5)*0.036
			var depth:=0.125+float((row+i)%3)*0.035
			var zz_width:=0.126+float(i%3)*0.025
			put("Stock",colors[(i*5+row+int(z))%7],Vector3(x+f*(0.22-depth*0.5),y+height*0.5+0.04,zz),Vector3(depth,height,zz_width))
			put("StockLabels","#e1d9bb",Vector3(x+f*0.221,y+height*0.56+0.04,zz),Vector3(0.006,height*0.35,zz_width*0.88))
			put("StockLabels","#4a5550",Vector3(x+f*0.226,y+height*0.56+0.04,zz+0.019),Vector3(0.004,0.012,zz_width*0.47))
			if i%3==0:
				put("StockLabels","#ebd4a0",Vector3(x+f*0.401,y+0.015,zz),Vector3(0.008,0.025,0.081))
	put("Fixtures","#294940",Vector3(x,1.92,z),Vector3(0.69,0.27,2.61))
	place_sign(title,Vector3(x+f*0.355,1.92,z),0.0037,"#fcecc6",f*PI*0.5)

func glass()->Material:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(0.40,0.65,0.64,0.17)
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness=0.25
	return m

func _process(_dt:float)->void:
	if not is_instance_valid(game.player):
		return
	var p:Vector3=game.player.global_position
	var inside:=p.x>7.30 and p.x<19.70 and p.z>=205.08 and p.z<221.68
	var view:=get_viewport().get_camera_3d()
	var overhead:=false
	if is_instance_valid(view):
		overhead=-view.global_transform.basis.z.y < -0.5
	var cut:bool=inside and game.top_down and overhead
	roof.visible=not cut
	fixtures.visible=not cut
