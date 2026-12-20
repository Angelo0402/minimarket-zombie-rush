extends RefCounted
## Original miniature sneaker pair. All glow is local material emission.

static func build(pickup:Node3D)->void:
	var leather:=_material(Color("#bd7d2d"),0.1)
	var seam:=_material(Color("#6c442b"),0.0)
	var sole:=_material(Color("#f8d994"),0.2)
	var glow:=_material(Color("#ffc96c"),0.82)
	pickup.set_meta(&"shoe_emission",glow)
	for i in 2:
		var shoe:=Node3D.new()
		shoe.name="GoldenShoeL" if i==0 else "GoldenShoeR"
		shoe.position=Vector3(-0.152+float(i)*0.304,0.0,0.060-float(i)*0.117)
		shoe.rotation.y=-0.14+float(i)*0.29
		pickup.add_child(shoe)
		_oval(shoe,Vector3(0,0.067,0),Vector3(0.258,0.108,0.470),sole)
		_oval(shoe,Vector3(0,0.101,-0.018),Vector3(0.230,0.136,0.433),leather)
		_oval(shoe,Vector3(0,0.154,0.103),Vector3(0.219,0.213,0.245),leather)
		_oval(shoe,Vector3(0,0.238,0.108),Vector3(0.127,0.045,0.132),seam)
		_box(shoe,Vector3(0,0.093,0),Vector3(0.244,0.026,0.435),glow)
		for stripe in 3:
			_box(shoe,Vector3(0,0.161+float(stripe)*0.020,-0.067+float(stripe)*0.052),Vector3(0.113,0.016,0.020),sole)
		for side in [-1.0,1.0]:
			var flare:=_box(shoe,Vector3(side*0.111,0.131,0.047),Vector3(0.013,0.031,0.166),glow)
			flare.rotation.x=-0.23

static func pulse(pickup:Node3D,remaining:float)->void:
	var glow:=pickup.get_meta(&"shoe_emission",null) as StandardMaterial3D
	if glow==null:
		return
	var phase:=(10.0-remaining) if remaining>5.0 else (5.0-remaining)*3.0
	glow.emission_energy_multiplier=0.82 if remaining>10.0 else lerpf(0.26,1.06,0.5+0.5*cos(TAU*phase))

static func draw_icon(canvas:Control,center:Vector2,scale:float,alpha:float)->void:
	var path:=PackedVector2Array()
	for at in [Vector2(-6,-10),Vector2(2,-10),Vector2(5,-2),Vector2(14,1),Vector2(18,5),Vector2(17,9),Vector2(-8,9),Vector2(-9,4)]:
		path.append(center+at*scale)
	canvas.draw_colored_polygon(path,Color(1.0,0.76,0.38,alpha))
	path.append(path[0])
	canvas.draw_polyline(path,Color(0.21,0.12,0.08,alpha),1.9*scale,true)
	canvas.draw_line(center+Vector2(-6,5)*scale,center+Vector2(14,5)*scale,Color(1.0,0.89,0.68,alpha),2.0*scale,true)
	for i in 3:
		var y:float=-5.0+5.0*float(i)
		canvas.draw_line(center+Vector2(-22.0+float(i)*2.0,y)*scale,center+Vector2(-12.0,y)*scale,Color(0.6,0.89,1.0,alpha),1.9*scale,true)

static func _material(color:Color,energy:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.48
	m.metallic=0.36
	m.emission_enabled=energy>0
	m.emission=color
	m.emission_energy_multiplier=energy
	return m

static func _oval(root:Node3D,p:Vector3,size:Vector3,m:Material)->void:
	var sphere:=SphereMesh.new()
	sphere.radial_segments=8
	sphere.rings=3
	sphere.height=1.0
	var node:=MeshInstance3D.new()
	node.mesh=sphere
	node.position=p
	node.scale=size
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

static func _box(root:Node3D,p:Vector3,size:Vector3,m:Material)->MeshInstance3D:
	var cube:=BoxMesh.new()
	cube.size=size
	var node:=MeshInstance3D.new()
	node.mesh=cube
	node.position=p
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node
