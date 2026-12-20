extends RefCounted
## One original ceramic plate silhouette, with a blue center for armor.
static func build(root:Node3D)->void:
	var shape:=PackedVector2Array([Vector2(-0.22,-0.23),Vector2(0.20,-0.23),Vector2(0.24,-0.12),Vector2(0.20,0.16),Vector2(0.10,0.23),Vector2(-0.13,0.23),Vector2(-0.23,0.14)])
	var outer:=_shell(root,shape,0.048,Color("#4b697a"),0.08)
	outer.name="CeramicPlate"
	var blue:=_shell(root,shape,0.012,Color("#68c9ff"),0.60)
	blue.scale=Vector3(0.78,0.76,1.0)
	blue.position.z=0.060
	blue.rotation.z=-0.10
	blue.name="ArmorInset"
	var back:=_shell(root,shape,0.009,Color("#253849"),0.02)
	back.position.z=-0.049
	back.scale=Vector3(0.87,0.86,1.0)
	for i in 2:
		var strip:=MeshInstance3D.new()
		var plank:=BoxMesh.new()
		plank.size=Vector3(0.025,0.30,0.014)
		strip.mesh=plank
		strip.material_override=_material(Color("#283549"),0.0)
		strip.position=Vector3(-0.085+float(i)*0.16,-0.015,-0.059)
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(strip)
	root.set_meta(&"plate_emission",blue.material_override)

static func _shell(root:Node3D,shape:PackedVector2Array,depth:float,color:Color,glow:float)->MeshInstance3D:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in shape.size():
		var a:=shape[i]
		var b:=shape[(i+1)%shape.size()]
		var af:=Vector3(a.x,a.y,depth)
		var bf:=Vector3(b.x,b.y,depth)
		var ab:=Vector3(a.x,a.y,-depth)
		var bb:=Vector3(b.x,b.y,-depth)
		for p in [Vector3(0,0,depth),bf,af,Vector3(0,0,-depth),ab,bb,af,bf,bb,af,bb,ab]:
			mesh.add_vertex(p)
	mesh.generate_normals()
	var model:=MeshInstance3D.new()
	model.mesh=mesh.commit()
	model.material_override=_material(color,glow)
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(model)
	return model

static func _material(color:Color,brightness:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.43
	m.metallic=0.38
	m.emission_enabled=brightness>0.0
	m.emission=color
	m.emission_energy_multiplier=brightness
	return m
