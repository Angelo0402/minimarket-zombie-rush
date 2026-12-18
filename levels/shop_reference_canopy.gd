extends RefCounted
## Original voxel-style shop graphics, aligned to the supplied photograph.
## No gameplay geometry: all nodes attach under one market cutaway anchor.
const COLD_GLASS=preload("res://levels/shop_reference_graphics/cold_glass.svg")
const BLUE_FISH=preload("res://levels/shop_reference_graphics/lottery_fish.svg")

static func slab(g:Node3D,parent:Node3D,pos:Vector3,size:Vector3,ink:String,glow:=0.0)->MeshInstance3D:
	return g.box(parent,pos,size,g.mat(Color(ink),0.77,glow))

static func ink(parent:Node3D,caption:String,where:Vector3,px:float,tint:String)->void:
	var label:=Label3D.new()
	label.text=caption
	label.position=where
	label.font_size=48
	label.pixel_size=px
	label.outline_size=0
	label.modulate=Color(tint)
	label.shaded=false
	label.double_sided=false
	parent.add_child(label)

static func illustration(parent:Node3D,texture:Texture2D,where:Vector3,param:Vector2)->void:
	var quad:=QuadMesh.new()
	quad.size=param
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold=0.39
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.albedo_texture=texture
	var pic:=MeshInstance3D.new()
	pic.mesh=quad
	pic.material_override=material
	pic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pic.position=where
	parent.add_child(pic)

static func poster(g:Node3D,p:Node3D,where:Vector3,yaw:float,s:Vector2,paper:String)->Node3D:
	var frame:=slab(g,p,where,Vector3(s.x+0.11,s.y+0.115,0.075),"#292e32")
	frame.rotation.y=yaw
	slab(g,frame,Vector3(0,0,0.040),Vector3(s.x,s.y,0.03),paper,0.42)
	return frame

static func fluorescents(g:Node3D,parent:Node3D)->void:
	var metal:Material=g.mat(Color("#636b6e"),0.72)
	var cap:Material=g.mat(Color("#d4d8cb"),0.57,0.075)
	var tube:Material=g.mat(Color("#fcfff1"),0.6,1.6)
	for x in [-3.05,3.05]:
		for z in [5.25,0.05,-5.3]:
			var p:=Vector3(float(x),3.64,float(z))
			g.box(parent,p,Vector3(0.48,0.14,2.68),metal)
			for side in [-1.0,1.0]:
				var at:=p+Vector3(0.117*float(side),-0.103,0)
				g.box(parent,at,Vector3(0.076,0.063,2.54),tube)
				for end in [-1.0,1.0]:
					g.box(parent,at+Vector3(0,0,1.265*float(end)),Vector3(0.105,0.079,0.065),cap)

static func pennants(g:Node3D,parent:Node3D)->void:
	var cable:Material=g.mat(Color("#353633"),0.91)
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [0.85,-5.72]:
		var phase:=0 if float(z)>0.0 else 2
		for j in range(12):
			var x:=-6.24+float(j)*1.135
			var reach:=-6.24+float(j+1)*1.135
			var y:=3.57-0.225*sin(float(j)*PI/12.0)
			var yy:=3.57-0.225*sin(float(j+1)*PI/12.0)
			var a:=Vector3(x,y,float(z))
			var b:=Vector3(reach,yy,float(z))
			var line:MeshInstance3D=g.box(parent,(a+b)*0.5,Vector3(a.distance_to(b),0.018,0.023),cable)
			line.rotation.z=atan2(yy-y,reach-x)
			var c:=Color(["#b44b43","#e3d0a1","#4c7780","#6d8e61","#a8673d","#464e6d"][(j+phase)%6])
			surface.set_color(c.lightened(0.1))
			surface.add_vertex(a+Vector3(0.09,-0.012,0.006))
			surface.set_color(c)
			surface.add_vertex(b+Vector3(-0.28,-0.012,0.006))
			surface.set_color(c.darkened(0.12))
			surface.add_vertex((a+b)*0.50+Vector3(-0.06,-0.39+0.045*float(j%2),0.04*float(j%3)))
	var cloth:=MeshInstance3D.new()
	cloth.mesh=surface.commit()
	cloth.material_override=material
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cloth)

static func cooler_ads(g:Node3D,parent:Node3D)->void:
	var gold:=poster(g,parent,Vector3(-5.07,3.05,-3.00),PI*0.5,Vector2(3.26,0.89),"#22688e")
	slab(g,gold,Vector3(0,0.338,0.060),Vector3(3.17,0.043,0.020),"#70abc1",0.15)
	slab(g,gold,Vector3(0,-0.364,0.060),Vector3(3.17,0.052,0.020),"#4290a7",0.20)
	ink(gold,"ICE COLD",Vector3(-0.53,0.179,0.070),0.0079,"#eef0e7")
	ink(gold,"GOLD",Vector3(-0.52,-0.151,0.070),0.0113,"#ffe196")
	illustration(gold,COLD_GLASS,Vector3(1.03,0.012,0.078),Vector2(0.95,0.82))
	var teal:=poster(g,parent,Vector3(-5.08,3.04,4.61),PI*0.5,Vector2(2.91,0.86),"#377079")
	slab(g,teal,Vector3(-1.26,0,0.062),Vector3(0.15,0.64,0.025),"#8cd9ca",0.3)
	ink(teal,"2 FOR $3",Vector3(-0.02,0.144,0.067),0.0082,"#e9eee0")
	ink(teal,"CHILLED FAVORITES",Vector3(0,-0.17,0.067),0.0048,"#d2e4d3")
	var aqua:=poster(g,parent,Vector3(-5.08,3.04,0.62),PI*0.5,Vector2(3.77,0.86),"#1d6873")
	slab(g,aqua,Vector3(0,0.302,0.063),Vector3(3.63,0.055,0.03),"#6fba8c",0.20)
	ink(aqua,"COLD DRINKS",Vector3(0,0.02,0.069),0.0075,"#e9eee0")
	ink(aqua,"EVERY DAY",Vector3(0,-0.243,0.069),0.0042,"#a9d4c7")
	var small:=poster(g,parent,Vector3(-5.08,3.04,-6.32),PI*0.5,Vector2(2.80,0.82),"#335f67")
	ink(small,"LOCAL PICKS",Vector3(0,0.032,0.069),0.0061,"#e0eada")

static func lottery(g:Node3D,p:Node3D)->void:
	var at:=Vector3(-0.28,2.997,-2.47)
	var sign:=poster(g,p,at,0,Vector2(3.34,1.17),"#e9ebd9")
	sign.name="Lottery_Juega_Hoy"
	slab(g,sign,Vector3(0,0.366,0.061),Vector3(3.32,0.422,0.022),"#64b3ca",0.4)
	slab(g,sign,Vector3(0,0.596,0.062),Vector3(3.43,0.054,0.041),"#d4d7bd",0.59)
	illustration(sign,BLUE_FISH,Vector3(-0.972,0.005,0.080),Vector2(1.292,1.151))
	ink(sign,"Lottery",Vector3(0.643,0.206,0.084),0.0122,"#bd4233")
	ink(sign,"Juega hoy",Vector3(0.615,-0.279,0.084),0.0086,"#2d4066")
	for x in [-1.47,1.47]:
		slab(g,p,at+Vector3(float(x),0.657,-0.018),Vector3(0.025,0.179,0.026),"#383b41")

static func apply(g:Node3D)->void:
	# The old colorful cross strips belonged to the previous iteration's ceiling
	# dressing. Leave actual ceiling and beams untouched; only retire that trim.
	for i in range(g.overhead_panels.size()-1,-1,-1):
		var candidate:MeshInstance3D=g.overhead_panels[i]
		if candidate.mesh is BoxMesh and candidate.mesh.size.x>13.0 and candidate.mesh.size.z<0.20:
			candidate.hide()
			g.overhead_panels.remove_at(i)
	var anchor:=MeshInstance3D.new()
	anchor.name="PhotoStoreCanopy"
	g.add_child(anchor)
	g.overhead_panels.append(anchor)
	fluorescents(g,anchor)
	pennants(g,anchor)
	cooler_ads(g,anchor)
	lottery(g,anchor)
