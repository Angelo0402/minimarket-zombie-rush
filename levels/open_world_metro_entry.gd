extends RefCounted
## Metro entrance in the west setback. Existing street plane is never cut, so
## the dark stair surface and shallow tread bands sit entirely above pavement.
const INTERACT_AT:=Vector3(-10,0,108.4)
const RETURN_AT:=Vector3(-9.1,0,108.4)
const Yard:=preload("res://levels/open_world_service_yard.gd")
static func solids()->Array[AABB]:
	return [
		AABB(Vector3(-14.1,0,106.95),Vector3(3.45,1.13,.16)),
		AABB(Vector3(-14.1,0,109.69),Vector3(3.45,1.13,.16)),
		AABB(Vector3(-14.12,0,106.95),Vector3(.17,2.66,2.9))]
static func build(g:Node3D)->Node3D:
	var existing:=g.get_node_or_null("MetroServiceEntrance") as Node3D
	if existing:return existing
	var root:=Node3D.new()
	root.name="MetroServiceEntrance"
	g.add_child(root)
	var parts:Dictionary={}
	for z in [107.03,109.77]:
		Yard.put(parts,"stone",Vector3(-12.375,.27,z),Vector3(3.45,.54,.16))
		Yard.put(parts,"rail",Vector3(-12.375,1.055,z),Vector3(3.45,.15,.16))
		for x in [-13.98,-12.38,-10.75]:Yard.put(parts,"rail",Vector3(x,.78,z),Vector3(.10,.49,.12))
	Yard.put(parts,"tile",Vector3(-14.035,1.33,108.4),Vector3(.17,2.66,2.9))
	Yard.put(parts,"rail",Vector3(-13.91,1.90,108.4),Vector3(.10,.52,2.67))
	Yard.put(parts,"mint",Vector3(-13.84,2.20,108.4),Vector3(.07,.06,2.5))
	for i in 7:
		var h:=.065+.025*(6-i)
		Yard.put(parts,"stone",Vector3(-10.82-.45*i,h*.5,108.4),Vector3(.45,h,2.55))
		Yard.put(parts,"edge",Vector3(-10.61-.45*i,h+.004,108.4),Vector3(.03,.008,2.53))
	var colors:={"stone":"434c57","rail":"1d3036","tile":"307576","mint":"9bffe7","edge":"ad9967"}
	for k in parts:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color.from_string(colors[k],Color.GRAY)
		mat.roughness=.68
		if k=="mint":
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
		var cube:=BoxMesh.new()
		cube.material=mat
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=cube
		batch.instance_count=parts[k].size()
		for i in batch.instance_count:batch.set_instance_transform(i,parts[k][i])
		var mesh:=MultiMeshInstance3D.new()
		mesh.name="Metro_"+str(k)
		mesh.multimesh=batch
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	var sign:=Label3D.new()
	sign.name="StationSign"
	sign.text="M   |   METRO"
	sign.position=Vector3(-13.846,1.90,108.4)
	sign.rotation.y=PI*.5
	sign.font_size=54
	sign.pixel_size=.004
	sign.modulate=Color("#d1ffed")
	root.add_child(sign)
	return root
